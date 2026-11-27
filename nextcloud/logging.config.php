<?php
/**
 * Nextcloud Logging Configuration
 * Active les logs d'audit pour tous les événements de sécurité
 */

$CONFIG = array(
  // Niveau de log : 0=debug, 1=info, 2=warning, 3=error, 4=fatal
  'loglevel' => 2,

  // Fichier de log personnalisé
  'logfile' => '/var/log/nextcloud/nextcloud.log',

  // Format JSON pour parsing facile par Logstash
  'log_type' => 'file',
  'logdateformat' => 'Y-m-d H:i:s',

  // Activer les logs d'audit
  'log_authfailip' => true,

  // Timezone
  'logtimezone' => 'Europe/Brussels',

  // Rotation des logs (100 MB max)
  'log_rotate_size' => 100 * 1024 * 1024,
);
