pipeline {
    agent any 

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        NS = 'biblio'
    }

    stages {
        stage('Checkout') {
            steps { checkout scm }
        }

        stage('Prerequis') {
            steps {
                sh '''
                    docker version --format '{{.Server.Version}}'
                    minikube status
                    kubectl get nodes
                    kubectl -n $NS get secret db-secret app-secret
                '''
            }
        }

        stage('Tests backend') {
            when { expression { fileExists('backend/src/test') } }
            steps {
                sh '''
                    mkdir -p $HOME/.m2-jenkins
                    docker run --rm -u $(id -u):$(id -g) -e HOME=/tmp \
                        -v "$WORKSPACE/backend":/app \
                        -v "$HOME/.m2-jenkins":/tmp/.m2 \
                        -w /app maven:3.9-eclipse-temurin-17 mvn -B -q test
                '''
            }
        }

        stage('Build images') {
            steps {
                sh 'docker build -t biblio-backend:build-${BUILD_NUMBER} backend'
                sh 'docker build -t biblio-frontend:build-${BUILD_NUMBER} frontend'
            }
        }

        stage('Load Minikube') {
            steps {
                sh 'minikube image load biblio-backend:build-${BUILD_NUMBER}'
                sh 'minikube image load biblio-frontend:build-${BUILD_NUMBER}'
                sh '''
                    minikube image ls | grep "biblio-backend:build-${BUILD_NUMBER}"
                    minikube image ls | grep "biblio-frontend:build-${BUILD_NUMBER}"
                '''
            }
        }

        stage('Deploy') {
            steps {
                sh '''
                    kubectl apply -f k8s/00-namespace.yaml -f k8s/02-configmap.yaml \
                                  -f k8s/10-db.yaml -f k8s/40-backup.yaml
                    sed "s|biblio-backend:[A-Za-z0-9._-]*|biblio-backend:build-${BUILD_NUMBER}|" k8s/20-backend.yaml | kubectl apply -f -
                    sed "s|biblio-frontend:[A-Za-z0-9._-]*|biblio-frontend:build-${BUILD_NUMBER}|" k8s/30-frontend.yaml | kubectl apply -f -
                    kubectl -n $NS rollout status deploy/backend --timeout=600s
                    kubectl -n $NS rollout status deploy/frontend --timeout=120s
                    kubectl -n $NS annotate deploy/backend kubernetes.io/change-cause="build-${BUILD_NUMBER}" --overwrite
                '''
            }
        }

        stage('Smoke test') {
            steps {
                sh 'sh tests/smoke.sh $NS'
                sh 'kubectl -n $NS get deploy,pods'
            }
        }
    }

    post {
        failure {
            sh '''
                for d in backend frontend; do
                    img=$(kubectl -n $NS get deploy/$d -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || true)
                    case "$img" in
                        *:build-${BUILD_NUMBER})
                          echo "retour arriere de $d"
                          kubectl -n $NS rollout undo deploy/$d ;;
                    esac
                done
            '''
            echo 'Pipeline en echec : Lire la sortie de l etape en rouge'
        }
        success { echo "Deploiement OK : build-${BUILD_NUMBER}" }
        always { sh 'docker image prune -f || true' }
    }
}