insert into public.server_types (id, name, default_update_thread_limit) values 
(default, 'agent_host', 1),
(default, 'application_server', 8),
(default, 'database_server', 1),
-- (default, 'file_server', 20),
-- (default, 'application_hypervisor', 24),
(default, 'dbms_hypervisor', 5);

insert into public.settings (name, value_type, value_b, value_i, value_inval) values 
('all_servers_are_unavailable_for_updates', 0, false, null, null),
('priority_update_anti_cheat_control_period', 2, null, null, '3 months'::interval),
('priority_update_anti_cheat_reactivation_limit_per_period', 1, null, 3, null),
('priority_update_eligible_period', 2, null, null, '48 hours'::interval),
('heartbeat_absence_time_limit', 2, null, null, '3 minutes'::interval),
('backoff_timeout_start_value', 2, null, null, '11 minutes'::interval),
('backoff_timeout_max_value', 2, null, null, '15 hours'::interval),
('backoff_timeout_multiplier', 1, null, 3, null), -- Heartbeat once every minute, 3 heartbeats skipped = 3 minutes
('update_history_error_storage_period', 2, null, null, '3650 days'::interval),
('update_history_step_storage_period', 2, null, null, '3650 days'::interval),
('update_history_stage_storage_period', 2, null, null, '3650 days'::interval),
('update_history_task_storage_period', 2, null, null, '3650 days'::interval);

insert into public.event_types (id, name) values 
(default, 'TaskStart'),
(default, 'TaskFinish'),
(default, 'StageStart'),
(default, 'StageFinish'),
(default, 'InfobaseSessionsStartBanOn'),
(default, 'InfobaseBackup'),
(default, 'ConfigFileApplication'),
(default, 'ThinClientStartSSLHandlersActivation'),
(default, 'InfobaseSessionsStartBanOff'),
(default, 'Error');