#!/bin/bash
echo "$(date '+%F %T') | $1 | $2 | $3 | $4" >> /var/log/nagios4/biblio_notifications.log