-------------------------------------------------------------------
-- Configuration versions --
-------------------------------------------------------------------

DO 
$$declare
  conf_name varchar(100);
  conf_desc varchar(100);
  conf_vendor varchar(200);
  last_ver int;
  conf_id int;
  branch_id int;
begin

  -- 1.usf
  conf_name = 'УправлениеНебольшойФирмой';
  conf_desc = 'Управление строительной фирмой';
  conf_vendor = 'Яуза Софт';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '3', '0', '10', '178', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '3', '0', '9', '163', true, 0),
      (default, branch_id, '3', '0', '8', '109', true, 0),
      (default, branch_id, '3', '0', '7', '113', true, 0),
      (default, branch_id, '3', '0', '6', '126', true, 0),
      (default, branch_id, '3', '0', '5', '199', true, 0),
      (default, branch_id, '3', '0', '4', '128', true, 0),
      (default, branch_id, '3', '0', '4', '65', true, 0),
      (default, branch_id, '3', '0', '3', '147', true, 0),
      (default, branch_id, '3', '0', '2', '164', true, 0),
      (default, branch_id, '3', '0', '1', '216', true, 0),
      (default, branch_id, '1', '6', '27', '190', true, 0),
      (default, branch_id, '1', '6', '26', '132', true, 0),
      (default, branch_id, '1', '6', '25', '236', true, 0),
      (default, branch_id, '1', '6', '25', '152', true, 0),
      (default, branch_id, '1', '6', '25', '139', true, 0),
      (default, branch_id, '1', '6', '24', '136', true, 0),
      (default, branch_id, '1', '6', '24', '92', true, 0),
      (default, branch_id, '1', '6', '23', '75', true, 0),
      (default, branch_id, '1', '6', '22', '48', true, 0),
      (default, branch_id, '1', '6', '20', '159', true, 0),
      (default, branch_id, '1', '6', '19', '215', true, 0),
      (default, branch_id, '1', '6', '19', '160', true, 0),
      (default, branch_id, '1', '6', '19', '137', true, 0),
      (default, branch_id, '1', '6', '18', '98', true, 0),
      (default, branch_id, '1', '6', '17', '175', true, 0),
      (default, branch_id, '1', '6', '17', '152', true, 0),
      (default, branch_id, '1', '6', '17', '128', true, 0),
      (default, branch_id, '1', '6', '16', '178', true, 0),
      (default, branch_id, '1', '6', '16', '153', true, 0),
      (default, branch_id, '1', '6', '16', '132', true, 0),
      (default, branch_id, '1', '6', '16', '120', true, 0),
      (default, branch_id, '1', '6', '15', '55', true, 0),
      (default, branch_id, '1', '6', '15', '39', true, 0),
      (default, branch_id, '1', '6', '14', '89', true, 0),
      (default, branch_id, '1', '6', '13', '58', true, 0),
      (default, branch_id, '1', '6', '13', '48', true, 0),
      (default, branch_id, '1', '6', '13', '35', true, 0),
      (default, branch_id, '1', '6', '13', '29', true, 0),
      (default, branch_id, '1', '6', '12', '4', true, 0),
      (default, branch_id, '1', '6', '11', '57', true, 0),
      (default, branch_id, '1', '6', '11', '55', true, 0),
      (default, branch_id, '1', '6', '11', '49', true, 0),
      (default, branch_id, '1', '6', '10', '56', true, 0),
      (default, branch_id, '1', '6', '10', '55', true, 0),
      (default, branch_id, '1', '6', '10', '38', true, 0),
      (default, branch_id, '1', '6', '9', '29', true, 0),
      (default, branch_id, '1', '6', '7', '59', true, 0),
      (default, branch_id, '1', '6', '6', '54', true, 0),
      (default, branch_id, '1', '6', '5', '28', true, 0),
      (default, branch_id, '1', '6', '5', '22', true, 0),
      (default, branch_id, '1', '6', '3', '13', true, 0);
  end if;

  -- 2.restaurant_fo
  conf_name = 'РесторанФронтОфис'; 
  conf_desc = '1С:Предприятие 8. Ресторан. Фронт-офис';
  conf_vendor = 'Компания "1С-Рарус"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '2', '3', '21', '29', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '2', '3', '20', '39', true, 0),
      (default, branch_id, '2', '3', '20', '38', true, 0),
      (default, branch_id, '2', '3', '19', '34', true, 0),
      (default, branch_id, '2', '3', '19', '33', true, 0),
      (default, branch_id, '2', '3', '20', '28', true, 0);
  end if;

  -- 3.ar_automation_crm31
  conf_name = 'КомплекснаяАвтоматизация_CRM';
  conf_desc = '1С:Комплексная автоматизация 2 + Модуль 1C:CRM 3';
  conf_vendor = 'Фирма "1С"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '2', '5', '21', '102', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '2', '5', '17', '198', true, 0),
      (default, branch_id, '2', '5', '21', '99', true, 0),
      (default, branch_id, '2', '5', '17', '196', true, 0),
      (default, branch_id, '2', '5', '20', '104', true, 0),
      (default, branch_id, '2', '5', '17', '194', true, 0),
      (default, branch_id, '2', '5', '17', '192', true, 0),
      (default, branch_id, '2', '5', '20', '101', true, 0),
      (default, branch_id, '2', '5', '17', '186', true, 0),
      (default, branch_id, '2', '5', '17', '185', true, 0),
      (default, branch_id, '2', '5', '20', '93', true, 0),
      (default, branch_id, '2', '5', '17', '183', true, 0),
      (default, branch_id, '2', '5', '20', '91', true, 0),
      (default, branch_id, '2', '5', '17', '179', true, 0),
      (default, branch_id, '2', '5', '20', '85', true, 0),
      (default, branch_id, '2', '5', '17', '172', true, 0),
      (default, branch_id, '2', '5', '20', '80', true, 0),
      (default, branch_id, '2', '5', '17', '169', true, 0),
      (default, branch_id, '2', '5', '20', '75', true, 0),
      (default, branch_id, '2', '5', '17', '168', true, 0),
      (default, branch_id, '2', '5', '20', '72', true, 0),
      (default, branch_id, '2', '5', '17', '164', true, 0),
      (default, branch_id, '2', '5', '20', '68', true, 0),
      (default, branch_id, '2', '5', '20', '66', true, 0),
      (default, branch_id, '2', '5', '17', '162', true, 0),
      (default, branch_id, '2', '5', '17', '160', true, 0),
      (default, branch_id, '2', '5', '20', '62', true, 0),
      (default, branch_id, '2', '5', '17', '157', true, 0),
      (default, branch_id, '2', '5', '20', '58', true, 0),
      (default, branch_id, '2', '5', '17', '155', true, 0),
      (default, branch_id, '2', '5', '20', '55', true, 0),
      (default, branch_id, '2', '5', '17', '153', true, 0),
      (default, branch_id, '2', '5', '20', '51', true, 0),
      (default, branch_id, '2', '5', '20', '46', true, 0),
      (default, branch_id, '2', '5', '17', '151', true, 0),
      (default, branch_id, '2', '5', '17', '148', true, 0),
      (default, branch_id, '2', '5', '19', '74', true, 0),
      (default, branch_id, '2', '5', '17', '143', true, 0),
      (default, branch_id, '2', '5', '19', '69', true, 0),
      (default, branch_id, '2', '5', '19', '68', true, 0),
      (default, branch_id, '2', '5', '17', '140', true, 0),
      (default, branch_id, '2', '5', '19', '63', true, 0),
      (default, branch_id, '2', '5', '17', '138', true, 0),
      (default, branch_id, '2', '5', '19', '60', true, 0),
      (default, branch_id, '2', '5', '17', '134', true, 0),
      (default, branch_id, '2', '5', '19', '55', true, 0),
      (default, branch_id, '2', '5', '17', '130', true, 0),
      (default, branch_id, '2', '5', '19', '52', true, 0),
      (default, branch_id, '2', '5', '17', '128', true, 0),
      (default, branch_id, '2', '5', '19', '44', true, 0),
      (default, branch_id, '2', '5', '17', '122', true, 0),
      (default, branch_id, '2', '5', '18', '64', true, 0),
      (default, branch_id, '2', '5', '17', '117', true, 0),
      (default, branch_id, '2', '5', '18', '59', true, 0),
      (default, branch_id, '2', '5', '17', '113', true, 0),
      (default, branch_id, '2', '5', '17', '110', true, 0),
      (default, branch_id, '2', '5', '18', '50', true, 0),
      (default, branch_id, '2', '5', '18', '41', true, 0),
      (default, branch_id, '2', '5', '17', '106', true, 0),
      (default, branch_id, '2', '5', '17', '96', true, 0),
      (default, branch_id, '2', '5', '17', '95', true, 0),
      (default, branch_id, '2', '5', '17', '90', true, 0),
      (default, branch_id, '2', '5', '17', '84', true, 0),
      (default, branch_id, '2', '5', '17', '74', true, 0),
      (default, branch_id, '2', '5', '16', '115', true, 0),
      (default, branch_id, '2', '5', '12', '270', true, 0),
      (default, branch_id, '2', '5', '12', '265', true, 0),
      (default, branch_id, '2', '5', '16', '107', true, 0),
      (default, branch_id, '2', '5', '16', '101', true, 0),
      (default, branch_id, '2', '5', '12', '260', true, 0),
      (default, branch_id, '2', '5', '12', '256', true, 0),
      (default, branch_id, '2', '5', '16', '97', true, 0),
      (default, branch_id, '2', '5', '16', '91', true, 0),
      (default, branch_id, '2', '5', '12', '251', true, 0),
      (default, branch_id, '2', '5', '16', '81', true, 0),
      (default, branch_id, '2', '5', '12', '243', true, 0),
      (default, branch_id, '2', '5', '16', '80', true, 0),
      (default, branch_id, '2', '5', '12', '238', true, 0),
      (default, branch_id, '2', '5', '16', '74', true, 0),
      (default, branch_id, '2', '5', '12', '232', true, 0),
      (default, branch_id, '2', '5', '16', '68', true, 0),
      (default, branch_id, '2', '5', '12', '222', true, 0),
      (default, branch_id, '2', '5', '15', '111', true, 0),
      (default, branch_id, '2', '5', '12', '215', true, 0),
      (default, branch_id, '2', '5', '15', '103', true, 0),
      (default, branch_id, '2', '5', '12', '208', true, 0),
      (default, branch_id, '2', '5', '15', '96', true, 0),
      (default, branch_id, '2', '5', '15', '82', true, 0),
      (default, branch_id, '2', '5', '12', '195', true, 0),
      (default, branch_id, '2', '5', '12', '185', true, 0),
      (default, branch_id, '2', '5', '15', '69', true, 0),
      (default, branch_id, '2', '5', '15', '65', true, 0),
      (default, branch_id, '2', '5', '12', '178', true, 0),
      (default, branch_id, '2', '5', '15', '57', true, 0),
      (default, branch_id, '2', '5', '12', '167', true, 0),
      (default, branch_id, '2', '5', '15', '49', true, 0),
      (default, branch_id, '2', '5', '12', '165', true, 0),
      (default, branch_id, '2', '5', '15', '40', true, 0),
      (default, branch_id, '2', '5', '14', '82', true, 0),
      (default, branch_id, '2', '5', '8', '443', true, 0),
      (default, branch_id, '2', '5', '8', '420', true, 0),
      (default, branch_id, '2', '5', '8', '429', true, 0),
      (default, branch_id, '2', '5', '12', '147', true, 0),
      (default, branch_id, '2', '5', '12', '135', true, 0),
      (default, branch_id, '2', '5', '12', '130', true, 0),
      (default, branch_id, '2', '5', '13', '109', true, 0),
      (default, branch_id, '2', '5', '12', '121', true, 0),
      (default, branch_id, '2', '5', '13', '104', true, 0),
      (default, branch_id, '2', '5', '12', '111', true, 0),
      (default, branch_id, '2', '5', '13', '98', true, 0),
      (default, branch_id, '2', '5', '12', '107', true, 0),
      (default, branch_id, '2', '5', '12', '102', true, 0),
      (default, branch_id, '2', '5', '13', '82', true, 0),
      (default, branch_id, '2', '5', '12', '99', true, 0),
      (default, branch_id, '2', '5', '13', '74', true, 0),
      (default, branch_id, '2', '5', '12', '95', true, 0),
      (default, branch_id, '2', '5', '12', '87', true, 0),
      (default, branch_id, '2', '5', '12', '80', true, 0),
      (default, branch_id, '2', '5', '12', '73', true, 0),
      (default, branch_id, '2', '5', '12', '64', true, 0),
      (default, branch_id, '2', '5', '12', '60', true, 0),
      (default, branch_id, '2', '5', '12', '53', true, 0),
      (default, branch_id, '2', '5', '11', '97', true, 0),
      (default, branch_id, '2', '5', '11', '96', true, 0),
      (default, branch_id, '2', '5', '11', '86', true, 0),
      (default, branch_id, '2', '5', '11', '79', true, 0),
      (default, branch_id, '2', '5', '11', '70', true, 0),
      (default, branch_id, '2', '5', '11', '66', true, 0),
      (default, branch_id, '2', '5', '11', '56', true, 0),
      (default, branch_id, '2', '5', '10', '93', true, 0),
      (default, branch_id, '2', '5', '10', '84', true, 0),
      (default, branch_id, '2', '5', '10', '74', true, 0),
      (default, branch_id, '2', '5', '10', '73', true, 0),
      (default, branch_id, '2', '5', '10', '63', true, 0),
      (default, branch_id, '2', '5', '10', '52', true, 0),
      (default, branch_id, '2', '5', '10', '46', true, 0),
      (default, branch_id, '2', '5', '9', '143', true, 0),
      (default, branch_id, '2', '5', '9', '135', true, 0),
      (default, branch_id, '2', '5', '9', '131', true, 0),
      (default, branch_id, '2', '5', '9', '125', true, 0),
      (default, branch_id, '2', '5', '9', '119', true, 0),
      (default, branch_id, '2', '5', '8', '303', true, 0),
      (default, branch_id, '2', '5', '8', '295', true, 0),
      (default, branch_id, '2', '5', '8', '287', true, 0),
      (default, branch_id, '2', '5', '8', '268', true, 0),
      (default, branch_id, '2', '5', '8', '267', true, 0),
      (default, branch_id, '2', '5', '8', '263', true, 0),
      (default, branch_id, '2', '5', '8', '254', true, 0),
      (default, branch_id, '2', '5', '8', '245', true, 0),
      (default, branch_id, '2', '5', '8', '240', true, 0),
      (default, branch_id, '2', '5', '8', '232', true, 0),
      (default, branch_id, '2', '5', '8', '221', true, 0),
      (default, branch_id, '2', '5', '8', '207', true, 0),
      (default, branch_id, '2', '5', '8', '191', true, 0),
      (default, branch_id, '2', '5', '7', '402', true, 0),
      (default, branch_id, '2', '4', '14', '181', true, 0),
      (default, branch_id, '2', '5', '7', '394', true, 0),
      (default, branch_id, '2', '4', '14', '176', true, 0),
      (default, branch_id, '2', '5', '7', '390', true, 0),
      (default, branch_id, '2', '5', '7', '383', true, 0),
      (default, branch_id, '2', '4', '14', '164', true, 0),
      (default, branch_id, '2', '5', '7', '366', true, 0),
      (default, branch_id, '2', '5', '7', '359', true, 0),
      (default, branch_id, '2', '4', '14', '148', true, 0),
      (default, branch_id, '2', '4', '14', '140', true, 0),
      (default, branch_id, '2', '4', '14', '129', true, 0),
      (default, branch_id, '2', '5', '7', '336', true, 0),
      (default, branch_id, '2', '4', '14', '121', true, 0),
      (default, branch_id, '2', '5', '7', '324', true, 0),
      (default, branch_id, '2', '4', '14', '115', true, 0),
      (default, branch_id, '2', '5', '7', '316', true, 0),
      (default, branch_id, '2', '4', '14', '109', true, 0),
      (default, branch_id, '2', '5', '7', '308', true, 0),
      (default, branch_id, '2', '5', '7', '298', true, 0),
      (default, branch_id, '2', '4', '14', '95', true, 0),
      (default, branch_id, '2', '5', '7', '288', true, 0),
      (default, branch_id, '2', '5', '7', '279', true, 0),
      (default, branch_id, '2', '4', '14', '85', true, 0),
      (default, branch_id, '2', '5', '7', '269', true, 0),
      (default, branch_id, '2', '4', '14', '78', true, 0),
      (default, branch_id, '2', '5', '7', '255', true, 0),
      (default, branch_id, '2', '4', '13', '282', true, 0),
      (default, branch_id, '2', '4', '13', '281', true, 0),
      (default, branch_id, '2', '4', '13', '278', true, 0),
      (default, branch_id, '2', '4', '13', '275', true, 0),
      (default, branch_id, '2', '4', '13', '271', true, 0),
      (default, branch_id, '2', '4', '13', '269', true, 0),
      (default, branch_id, '2', '4', '13', '243', true, 0),
      (default, branch_id, '2', '4', '13', '227', true, 0),
      (default, branch_id, '2', '4', '13', '209', true, 0),
      (default, branch_id, '2', '4', '13', '203', true, 0),
      (default, branch_id, '2', '4', '13', '189', true, 0),
      (default, branch_id, '2', '4', '13', '188', true, 0),
      (default, branch_id, '2', '4', '13', '187', true, 0),
      (default, branch_id, '2', '4', '13', '180', true, 0),
      (default, branch_id, '2', '4', '13', '170', true, 0),
      (default, branch_id, '2', '4', '13', '156', true, 0),
      (default, branch_id, '2', '4', '13', '149', true, 0),
      (default, branch_id, '2', '4', '13', '155', true, 0),
      (default, branch_id, '2', '4', '13', '148', true, 0),
      (default, branch_id, '2', '4', '13', '136', true, 0),
      (default, branch_id, '2', '4', '13', '123', true, 0),
      (default, branch_id, '2', '4', '13', '119', true, 0),
      (default, branch_id, '2', '4', '13', '103', true, 0),
      (default, branch_id, '2', '4', '13', '96', true, 0),
      (default, branch_id, '2', '4', '13', '85', true, 0),
      (default, branch_id, '2', '4', '13', '73', true, 0),
      (default, branch_id, '2', '4', '13', '71', true, 0),
      (default, branch_id, '2', '4', '13', '57', true, 0),
      (default, branch_id, '2', '4', '13', '51', true, 0),
      (default, branch_id, '2', '4', '12', '103', true, 0),
      (default, branch_id, '2', '4', '12', '102', true, 0),
      (default, branch_id, '2', '4', '12', '96', true, 0),
      (default, branch_id, '2', '4', '12', '91', true, 0),
      (default, branch_id, '2', '4', '12', '81', true, 0),
      (default, branch_id, '2', '4', '12', '77', true, 0),
      (default, branch_id, '2', '4', '12', '75', true, 0),
      (default, branch_id, '2', '4', '12', '71', true, 0),
      (default, branch_id, '2', '4', '12', '64', true, 0),
      (default, branch_id, '2', '4', '11', '106', true, 0),
      (default, branch_id, '2', '4', '11', '104', true, 0),
      (default, branch_id, '2', '4', '11', '102', true, 0),
      (default, branch_id, '2', '4', '11', '100', true, 0),
      (default, branch_id, '2', '4', '11', '98', true, 0),
      (default, branch_id, '2', '4', '11', '92', true, 0),
      (default, branch_id, '2', '4', '11', '88', true, 0),
      (default, branch_id, '2', '4', '11', '71', true, 0),
      (default, branch_id, '2', '4', '11', '67', true, 0),
      (default, branch_id, '2', '4', '11', '65', true, 0),
      (default, branch_id, '2', '4', '11', '63', true, 0);
  end if;

  -- 4.retail_shop_optic
  conf_name = 'РозницаСалонОптики';
  conf_desc = 'Розница 8. Салон оптики, редакция 3.0';
  conf_vendor = 'Фирма "1С-Рарус"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '3', '0', '10', '235', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '3', '0', '10', '225', true, 0),
      (default, branch_id, '3', '0', '10', '210', true, 0),
      (default, branch_id, '3', '0', '10', '178', true, 0),
      (default, branch_id, '3', '0', '10', '172', true, 0),
      (default, branch_id, '3', '0', '10', '149', true, 0),
      (default, branch_id, '3', '0', '10', '143', true, 0),
      (default, branch_id, '3', '0', '10', '126', true, 0),
      (default, branch_id, '3', '0', '9', '191', true, 0),
      (default, branch_id, '3', '0', '9', '163', true, 0),
      (default, branch_id, '3', '0', '9', '150', true, 0),
      (default, branch_id, '3', '0', '9', '136', true, 0),
      (default, branch_id, '3', '0', '9', '123', true, 0),
      (default, branch_id, '3', '0', '9', '105', true, 0),
      (default, branch_id, '3', '0', '8', '109', true, 0),
      (default, branch_id, '3', '0', '8', '91', true, 0),
      (default, branch_id, '3', '0', '8', '40', true, 0);
  end if;

  -- 5.retail_shop_btts
  conf_name = 'РозницаМагазинБТCC';
  conf_desc = 'Розница 8. Магазин бытовой техники и средств связи, редакция 3.0';
  conf_vendor = 'Фирма "1С-Рарус"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '3', '0', '10', '235', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '3', '0', '10', '225', true, 0),
      (default, branch_id, '3', '0', '10', '210', true, 0),
      (default, branch_id, '3', '0', '10', '178', true, 0),
      (default, branch_id, '3', '0', '10', '172', true, 0),
      (default, branch_id, '3', '0', '10', '149', true, 0),
      (default, branch_id, '3', '0', '10', '143', true, 0),
      (default, branch_id, '3', '0', '10', '126', true, 0),
      (default, branch_id, '3', '0', '9', '191', true, 0),
      (default, branch_id, '3', '0', '9', '163', true, 0),
      (default, branch_id, '3', '0', '9', '150', true, 0),
      (default, branch_id, '3', '0', '9', '136', true, 0),
      (default, branch_id, '3', '0', '9', '123', true, 0),
      (default, branch_id, '3', '0', '9', '105', true, 0),
      (default, branch_id, '3', '0', '8', '109', true, 0),
      (default, branch_id, '3', '0', '8', '91', true, 0),
      (default, branch_id, '3', '0', '8', '73', true, 0),
      (default, branch_id, '3', '0', '8', '58', true, 0),
      (default, branch_id, '3', '0', '8', '40', true, 0),
      (default, branch_id, '3', '0', '7', '122', true, 0),
      (default, branch_id, '3', '0', '7', '113', true, 0),
      (default, branch_id, '3', '0', '7', '95', true, 0),
      (default, branch_id, '3', '0', '6', '210', true, 0),
      (default, branch_id, '3', '0', '6', '200', true, 0),
      (default, branch_id, '3', '0', '6', '171', true, 0),
      (default, branch_id, '3', '0', '6', '160', true, 0);
  end if;

  -- 6.retail_shop_book
  conf_name = 'РозницаКнижныйМагазин';
  conf_desc = 'Розница 8. Книжный магазин, редакция 2.3';
  conf_vendor = 'Фирма "1С-Рарус"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '2', '3', '21', '37', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available, 
      update_priority) values 
      (default, branch_id, '2', '3', '21', '31', true, 0),
      (default, branch_id, '2', '3', '21', '29', true, 0),
      (default, branch_id, '2', '3', '21', '24', true, 0),
      (default, branch_id, '2', '3', '21', '19', true, 0),
      (default, branch_id, '2', '3', '20', '38', true, 0),
      (default, branch_id, '2', '3', '20', '33', true, 0),
      (default, branch_id, '2', '3', '20', '28', true, 0),
      (default, branch_id, '2', '3', '20', '26', true, 0),
      (default, branch_id, '2', '3', '19', '33', true, 0),
      (default, branch_id, '2', '3', '19', '30', true, 0),
      (default, branch_id, '2', '3', '19', '24', true, 0),
      (default, branch_id, '2', '3', '18', '23', true, 0),
      (default, branch_id, '2', '3', '18', '17', true, 0),
      (default, branch_id, '2', '3', '18', '13', true, 0),
      (default, branch_id, '2', '3', '17', '26', true, 0),
      (default, branch_id, '2', '3', '17', '22', true, 0),
      (default, branch_id, '2', '3', '17', '19', true, 0),
      (default, branch_id, '2', '3', '17', '18', true, 0),
      (default, branch_id, '2', '3', '17', '15', true, 0),
      (default, branch_id, '2', '3', '16', '27', true, 0),
      (default, branch_id, '2', '3', '16', '21', true, 0),
      (default, branch_id, '2', '3', '16', '16', true, 0),
      (default, branch_id, '2', '3', '16', '15', true, 0),
      (default, branch_id, '2', '3', '15', '50', true, 0),
      (default, branch_id, '2', '3', '15', '47', true, 0),
      (default, branch_id, '2', '3', '15', '37', true, 0),
      (default, branch_id, '2', '3', '15', '33', true, 0),
      (default, branch_id, '2', '3', '15', '29', true, 0),
      (default, branch_id, '2', '3', '14', '26', true, 0),
      (default, branch_id, '2', '3', '14', '22', true, 0),
      (default, branch_id, '2', '3', '14', '18', true, 0),
      (default, branch_id, '2', '3', '14', '15', true, 0),
      (default, branch_id, '2', '3', '13', '33', true, 0),
      (default, branch_id, '2', '3', '13', '30', true, 0),
      (default, branch_id, '2', '3', '13', '26', true, 0),
      (default, branch_id, '2', '3', '13', '23', true, 0),
      (default, branch_id, '2', '3', '13', '18', true, 0),
      (default, branch_id, '2', '3', '13', '13', true, 0),
      (default, branch_id, '2', '3', '13', '10', true, 0),
      (default, branch_id, '2', '3', '12', '34', true, 0),
      (default, branch_id, '2', '3', '12', '33', true, 0),
      (default, branch_id, '2', '3', '11', '44', true, 0),
      (default, branch_id, '2', '3', '11', '43', true, 0),
      (default, branch_id, '2', '3', '11', '37', true, 0),
      (default, branch_id, '2', '3', '11', '33', true, 0),
      (default, branch_id, '2', '3', '11', '32', true, 0),
      (default, branch_id, '2', '3', '10', '61', true, 0),
      (default, branch_id, '2', '3', '10', '52', true, 0),
      (default, branch_id, '2', '3', '10', '43', true, 0),
      (default, branch_id, '2', '3', '10', '39', true, 0),
      (default, branch_id, '2', '3', '10', '35', true, 0),
      (default, branch_id, '2', '3', '10', '32', true, 0),
      (default, branch_id, '2', '3', '10', '24', true, 0),
      (default, branch_id, '2', '3', '9', '42', true, 0),
      (default, branch_id, '2', '3', '9', '37', true, 0),
      (default, branch_id, '2', '3', '9', '28', true, 0),
      (default, branch_id, '2', '3', '8', '27', true, 0),
      (default, branch_id, '2', '3', '8', '22', true, 0),
      (default, branch_id, '2', '3', '8', '17', true, 0),
      (default, branch_id, '2', '3', '7', '22', true, 0),
      (default, branch_id, '2', '3', '6', '28', true, 0),
      (default, branch_id, '2', '3', '6', '27', true, 0),
      (default, branch_id, '2', '3', '6', '25', true, 0),
      (default, branch_id, '2', '3', '6', '17', true, 0),
      (default, branch_id, '2', '3', '5', '35', true, 0),
      (default, branch_id, '2', '3', '5', '32', true, 0),
      (default, branch_id, '2', '3', '5', '28', true, 0),
      (default, branch_id, '2', '3', '5', '24', true, 0),
      (default, branch_id, '2', '3', '4', '33', true, 0),
      (default, branch_id, '2', '3', '3', '31', true, 0),
      (default, branch_id, '2', '3', '3', '25', true, 0),
      (default, branch_id, '2', '3', '3', '19', true, 0),
      (default, branch_id, '2', '3', '3', '12', true, 0),
      (default, branch_id, '2', '3', '2', '33', true, 0),
      (default, branch_id, '2', '3', '2', '28', true, 0),
      (default, branch_id, '2', '3', '1', '47', true, 0),
      (default, branch_id, '2', '3', '1', '40', true, 0),
      (default, branch_id, '2', '3', '1', '30', true, 0);
  end if;

  -- 7.accounting_be
  conf_name = 'БухгалтерияДляБеларуси';
  conf_desc = 'Бухгалтерия для Беларуси, редакция 2.1';
  conf_vendor = 'Фирма "1С"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '2', '1', '60', '5', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '2', '1', '59', '4', true, 0),
      (default, branch_id, '2', '1', '58', '11', true, 0),
      (default, branch_id, '2', '1', '58', '10', true, 0),
      (default, branch_id, '2', '1', '58', '9', true, 0),
      (default, branch_id, '2', '1', '57', '2', true, 0),
      (default, branch_id, '2', '1', '56', '8', true, 0),
      (default, branch_id, '2', '1', '55', '8', true, 0),
      (default, branch_id, '2', '1', '54', '6', true, 0),
      (default, branch_id, '2', '1', '53', '5', true, 0),
      (default, branch_id, '2', '1', '52', '4', true, 0),
      (default, branch_id, '2', '1', '51', '7', true, 0),
      (default, branch_id, '2', '1', '50', '5', true, 0),
      (default, branch_id, '2', '1', '50', '4', true, 0),
      (default, branch_id, '2', '1', '49', '5', true, 0),
      (default, branch_id, '2', '1', '49', '3', true, 0),
      (default, branch_id, '2', '1', '48', '5', true, 0),
      (default, branch_id, '2', '1', '47', '7', true, 0),
      (default, branch_id, '2', '1', '46', '5', true, 0),
      (default, branch_id, '2', '1', '46', '3', true, 0),
      (default, branch_id, '2', '1', '45', '5', true, 0),
      (default, branch_id, '2', '1', '44', '6', true, 0),
      (default, branch_id, '2', '1', '44', '5', true, 0),
      (default, branch_id, '2', '1', '43', '7', true, 0),
      (default, branch_id, '2', '1', '42', '10', true, 0),
      (default, branch_id, '2', '1', '42', '8', true, 0),
      (default, branch_id, '2', '1', '41', '3', true, 0),
      (default, branch_id, '2', '1', '40', '6', true, 0),
      (default, branch_id, '2', '1', '40', '5', true, 0),
      (default, branch_id, '2', '1', '39', '4', true, 0),
      (default, branch_id, '2', '1', '38', '8', true, 0),
      (default, branch_id, '2', '1', '38', '5', true, 0),
      (default, branch_id, '2', '1', '37', '5', true, 0),
      (default, branch_id, '2', '1', '36', '4', true, 0),
      (default, branch_id, '2', '1', '35', '20', true, 0),
      (default, branch_id, '2', '1', '35', '18', true, 0),
      (default, branch_id, '2', '1', '34', '7', true, 0),
      (default, branch_id, '2', '1', '34', '4', true, 0),
      (default, branch_id, '2', '1', '33', '6', true, 0),
      (default, branch_id, '2', '1', '32', '5', true, 0),
      (default, branch_id, '2', '1', '31', '4', true, 0),
      (default, branch_id, '2', '1', '30', '8', true, 0),
      (default, branch_id, '2', '1', '30', '7', true, 0),
      (default, branch_id, '2', '1', '30', '5', true, 0),
      (default, branch_id, '2', '1', '29', '9', true, 0),
      (default, branch_id, '2', '1', '29', '7', true, 0),
      (default, branch_id, '2', '1', '29', '5', true, 0),
      (default, branch_id, '2', '1', '28', '20', true, 0),
      (default, branch_id, '2', '1', '28', '19', true, 0),
      (default, branch_id, '2', '1', '28', '17', true, 0),
      (default, branch_id, '2', '1', '28', '16', true, 0),
      (default, branch_id, '2', '1', '28', '15', true, 0),
      (default, branch_id, '2', '1', '27', '20', true, 0),
      (default, branch_id, '2', '1', '27', '19', true, 0),
      (default, branch_id, '2', '1', '27', '18', true, 0),
      (default, branch_id, '2', '1', '27', '17', true, 0),
      (default, branch_id, '2', '1', '27', '15', true, 0),
      (default, branch_id, '2', '1', '26', '14', true, 0),
      (default, branch_id, '2', '1', '26', '12', true, 0),
      (default, branch_id, '2', '1', '26', '11', true, 0),
      (default, branch_id, '2', '1', '25', '8', true, 0),
      (default, branch_id, '2', '1', '24', '7', true, 0),
      (default, branch_id, '2', '1', '23', '18', true, 0),
      (default, branch_id, '2', '1', '23', '17', true, 0),
      (default, branch_id, '2', '1', '22', '8', true, 0),
      (default, branch_id, '2', '1', '21', '14', true, 0),
      (default, branch_id, '2', '1', '21', '10', true, 0),
      (default, branch_id, '2', '1', '20', '7', true, 0),
      (default, branch_id, '2', '1', '19', '3', true, 0),
      (default, branch_id, '2', '1', '18', '3', true, 0),
      (default, branch_id, '2', '1', '18', '2', true, 0),
      (default, branch_id, '2', '1', '17', '5', true, 0),
      (default, branch_id, '2', '1', '16', '4', true, 0),
      (default, branch_id, '2', '1', '16', '3', true, 0),
      (default, branch_id, '2', '1', '16', '2', true, 0),
      (default, branch_id, '2', '1', '15', '3', true, 0),
      (default, branch_id, '2', '1', '14', '4', true, 0),
      (default, branch_id, '2', '1', '13', '6', true, 0),
      (default, branch_id, '2', '1', '13', '5', true, 0),
      (default, branch_id, '2', '1', '13', '4', true, 0),
      (default, branch_id, '2', '1', '12', '3', true, 0),
      (default, branch_id, '2', '1', '11', '4', true, 0),
      (default, branch_id, '2', '1', '11', '3', true, 0),
      (default, branch_id, '2', '1', '10', '7', true, 0),
      (default, branch_id, '2', '1', '9', '6', true, 0),
      (default, branch_id, '2', '1', '9', '5', true, 0),
      (default, branch_id, '2', '1', '8', '5', true, 0),
      (default, branch_id, '2', '1', '7', '3', true, 0),
      (default, branch_id, '2', '1', '7', '2', true, 0),
      (default, branch_id, '2', '1', '6', '7', true, 0),
      (default, branch_id, '2', '1', '5', '6', true, 0),
      (default, branch_id, '2', '1', '5', '5', true, 0),
      (default, branch_id, '2', '1', '4', '10', true, 0),
      (default, branch_id, '2', '1', '3', '5', true, 0),
      (default, branch_id, '2', '1', '2', '7', true, 0),
      (default, branch_id, '2', '1', '2', '5', true, 0),
      (default, branch_id, '2', '1', '1', '26', true, 0),
      (default, branch_id, '2', '0', '15', '8', true, 0),
      (default, branch_id, '2', '0', '15', '7', true, 0),
      (default, branch_id, '2', '0', '14', '17', true, 0),
      (default, branch_id, '2', '0', '14', '16', true, 0),
      (default, branch_id, '2', '0', '13', '2', true, 0),
      (default, branch_id, '2', '0', '12', '7', true, 0),
      (default, branch_id, '2', '0', '11', '17', true, 0),
      (default, branch_id, '2', '0', '10', '14', true, 0),
      (default, branch_id, '2', '0', '9', '4', true, 0),
      (default, branch_id, '2', '0', '8', '7', true, 0),
      (default, branch_id, '2', '0', '8', '6', true, 0),
      (default, branch_id, '2', '0', '7', '7', true, 0),
      (default, branch_id, '2', '0', '6', '4', true, 0),
      (default, branch_id, '2', '0', '5', '4', true, 0),
      (default, branch_id, '2', '0', '4', '12', true, 0),
      (default, branch_id, '2', '0', '3', '15', true, 0),
      (default, branch_id, '2', '0', '2', '14', true, 0),
      (default, branch_id, '2', '0', '1', '72', true, 0);
  end if;

  -- 8.spa_salon
  conf_name = 'SPAСалон';
  conf_desc = '1С:SPA-Салон, редакция 3.0';
  conf_vendor = 'ООО "Лаборатория программного обеспечения"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;

    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '3', '0', '39', '1', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '3', '0', '38', '2', true, 0),
      (default, branch_id, '3', '0', '38', '1', true, 0),
      (default, branch_id, '3', '0', '37', '1', true, 0),
      (default, branch_id, '3', '0', '36', '1', true, 0),
      (default, branch_id, '3', '0', '35', '1', true, 0),
      (default, branch_id, '3', '0', '34', '1', true, 0),
      (default, branch_id, '3', '0', '33', '1', true, 0),
      (default, branch_id, '3', '0', '32', '2', true, 0),
      (default, branch_id, '3', '0', '32', '1', true, 0),
      (default, branch_id, '3', '0', '31', '1', true, 0),
      (default, branch_id, '3', '0', '30', '1', true, 0),
      (default, branch_id, '3', '0', '29', '1', true, 0),
      (default, branch_id, '3', '0', '28', '1', true, 0),
      (default, branch_id, '3', '0', '27', '1', true, 0),
      (default, branch_id, '3', '0', '26', '1', true, 0),
      (default, branch_id, '3', '0', '25', '1', true, 0),
      (default, branch_id, '3', '0', '24', '1', true, 0),
      (default, branch_id, '3', '0', '23', '1', true, 0),
      (default, branch_id, '3', '0', '22', '1', true, 0),
      (default, branch_id, '3', '0', '21', '1', true, 0),
      (default, branch_id, '3', '0', '20', '1', true, 0),
      (default, branch_id, '3', '0', '19', '2', true, 0),
      (default, branch_id, '3', '0', '18', '2', true, 0),
      (default, branch_id, '3', '0', '17', '1', true, 0),
      (default, branch_id, '3', '0', '16', '2', true, 0),
      (default, branch_id, '3', '0', '16', '1', true, 0),
      (default, branch_id, '3', '0', '15', '1', true, 0),
      (default, branch_id, '3', '0', '14', '2', true, 0),
      (default, branch_id, '3', '0', '13', '1', true, 0),
      (default, branch_id, '3', '0', '12', '1', true, 0),
      (default, branch_id, '3', '0', '11', '2', true, 0),
      (default, branch_id, '3', '0', '10', '1', true, 0),
      (default, branch_id, '3', '0', '9', '2', true, 0),
      (default, branch_id, '3', '0', '8', '1', true, 0),
      (default, branch_id, '3', '0', '7', '1', true, 0),
      (default, branch_id, '3', '0', '6', '1', true, 0),
      (default, branch_id, '3', '0', '5', '1', true, 0),
      (default, branch_id, '3', '0', '4', '1', true, 0),
      (default, branch_id, '3', '0', '3', '1', true, 0);
  end if;

  -- 9.crm
  conf_name = 'CRM';
  conf_desc = '1C:CRM, редакция 3.1';
  conf_vendor = 'ООО "1С-Рарус Специализированные Решения"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;
  
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '3', '1', '32', '10', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '3', '1', '31', '25', true, 0),
      (default, branch_id, '3', '1', '31', '15', true, 0),
      (default, branch_id, '3', '1', '31', '11', true, 0),
      (default, branch_id, '3', '1', '29', '16', true, 0),
      (default, branch_id, '3', '1', '29', '14', true, 0),
      (default, branch_id, '3', '1', '28', '15', true, 0),
      (default, branch_id, '3', '1', '28', '13', true, 0),
      (default, branch_id, '3', '1', '27', '13', true, 0),
      (default, branch_id, '3', '1', '27', '12', true, 0),
      (default, branch_id, '3', '1', '27', '11', true, 0),
      (default, branch_id, '3', '1', '26', '8', true, 0),
      (default, branch_id, '3', '1', '25', '10', true, 0),
      (default, branch_id, '3', '1', '25', '9', true, 0),
      (default, branch_id, '3', '1', '23', '8', true, 0),
      (default, branch_id, '3', '1', '23', '5', true, 0),
      (default, branch_id, '3', '0', '22', '6', true, 0),
      (default, branch_id, '3', '0', '22', '5', true, 0),
      (default, branch_id, '3', '0', '22', '2', true, 0),
      (default, branch_id, '3', '0', '22', '1', true, 0),
      (default, branch_id, '3', '0', '21', '7', true, 0),
      (default, branch_id, '3', '0', '21', '5', true, 0),
      (default, branch_id, '3', '0', '21', '4', true, 0),
      (default, branch_id, '3', '0', '21', '3', true, 0),
      (default, branch_id, '3', '0', '21', '2', true, 0),
      (default, branch_id, '3', '0', '21', '1', true, 0),
      (default, branch_id, '3', '0', '20', '15', true, 0),
      (default, branch_id, '3', '0', '20', '10', true, 0),
      (default, branch_id, '3', '0', '20', '1', true, 0),
      (default, branch_id, '3', '0', '19', '31', true, 0),
      (default, branch_id, '3', '0', '19', '30', true, 0),
      (default, branch_id, '3', '0', '19', '26', true, 0),
      (default, branch_id, '3', '0', '18', '31', true, 0),
      (default, branch_id, '3', '0', '18', '24', true, 0),
      (default, branch_id, '3', '0', '18', '23', true, 0),
      (default, branch_id, '3', '0', '18', '21', true, 0),
      (default, branch_id, '3', '0', '17', '38', true, 0),
      (default, branch_id, '3', '0', '17', '32', true, 0),
      (default, branch_id, '3', '0', '17', '31', true, 0),
      (default, branch_id, '3', '0', '17', '28', true, 0),
      (default, branch_id, '3', '0', '17', '25', true, 0),
      (default, branch_id, '3', '0', '16', '11', true, 0),
      (default, branch_id, '3', '0', '16', '9', true, 0),
      (default, branch_id, '3', '0', '16', '8', true, 0),
      (default, branch_id, '3', '0', '16', '7', true, 0),
      (default, branch_id, '3', '0', '16', '4', true, 0),
      (default, branch_id, '3', '0', '16', '3', true, 0),
      (default, branch_id, '3', '0', '16', '2', true, 0),
      (default, branch_id, '3', '0', '15', '7', true, 0),
      (default, branch_id, '3', '0', '15', '6', true, 0),
      (default, branch_id, '3', '0', '15', '5', true, 0),
      (default, branch_id, '3', '0', '15', '4', true, 0),
      (default, branch_id, '3', '0', '15', '3', true, 0),
      (default, branch_id, '3', '0', '14', '15', true, 0),
      (default, branch_id, '3', '0', '14', '14', true, 0),
      (default, branch_id, '3', '0', '14', '13', true, 0),
      (default, branch_id, '3', '0', '14', '12', true, 0),
      (default, branch_id, '3', '0', '13', '1', true, 0),
      (default, branch_id, '3', '0', '12', '26', true, 0),
      (default, branch_id, '3', '0', '12', '4', true, 0),
      (default, branch_id, '3', '0', '12', '3', true, 0),
      (default, branch_id, '3', '0', '12', '2', true, 0),
      (default, branch_id, '3', '0', '12', '1', true, 0),
      (default, branch_id, '3', '0', '11', '1', true, 0),
      (default, branch_id, '3', '0', '10', '1', true, 0),
      (default, branch_id, '3', '0', '9', '4', true, 0),
      (default, branch_id, '3', '0', '9', '2', true, 0),
      (default, branch_id, '3', '0', '8', '7', true, 0),
      (default, branch_id, '3', '0', '8', '6', true, 0),
      (default, branch_id, '3', '0', '7', '1', true, 0),
      (default, branch_id, '3', '0', '6', '4', true, 0),
      (default, branch_id, '3', '0', '6', '3', true, 0),
      (default, branch_id, '3', '0', '5', '18', true, 0),
      (default, branch_id, '3', '0', '5', '17', true, 0),
      (default, branch_id, '3', '0', '5', '6', true, 0),
      (default, branch_id, '3', '0', '4', '14', true, 0),
      (default, branch_id, '3', '0', '4', '12', true, 0),
      (default, branch_id, '3', '0', '3', '4', true, 0),
      (default, branch_id, '3', '0', '3', '3', true, 0),
      (default, branch_id, '3', '0', '3', '2', true, 0),
      (default, branch_id, '3', '0', '3', '1', true, 0),
      (default, branch_id, '3', '0', '2', '5', true, 0),
      (default, branch_id, '3', '0', '2', '4', true, 0),
      (default, branch_id, '3', '0', '2', '3', true, 0),
      (default, branch_id, '3', '0', '2', '2', true, 0),
      (default, branch_id, '3', '0', '2', '1', true, 0),
      (default, branch_id, '3', '0', '1', '7', true, 0),
      (default, branch_id, '3', '0', '1', '6', true, 0),
      (default, branch_id, '3', '0', '1', '5', true, 0),
      (default, branch_id, '3', '0', '1', '4', true, 0),
      (default, branch_id, '3', '0', '1', '3', true, 0),
      (default, branch_id, '3', '0', '1', '2', true, 0),
      (default, branch_id, '3', '0', '1', '1', true, 0);
  end if;

  -- 10.lmbcorp
  conf_name = 'ЛомбардКОРП';
  conf_desc = '1С:Ломбард КОРП, редакция 3.0';
  conf_vendor = 'ООО "Аксиома-софт"';

  select conf.id
  into conf_id
  from public.configurations as conf
  where conf.name = conf_desc;
  if not found then
    insert into public.configurations (id, internal_name, name, is_available, update_priority, vendor) values 
      (default, conf_name, conf_desc, true, default, conf_vendor) 
      returning id into conf_id;
    
    insert into public.version_branches (id, name, configuration, is_available) values 
      (default, format('%s, основная ветка', conf_desc), conf_id, true) 
      returning id into branch_id;
  
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values (default, branch_id, '3', '0', '170', '20', true, 0) 
      returning id into last_ver;

    insert into public.latest_versions_of_configurations (configuration, version) values 
      (conf_id, last_ver);

    insert into public.latest_versions_of_branches (branch, version) values (branch_id, last_ver);
    
    insert into public.configuration_versions (id, branch, release, subrelease, version, build, is_available,
      update_priority) values 
      (default, branch_id, '3', '0', '170', '19', true, 0),
      (default, branch_id, '3', '0', '167', '38', true, 0),
      (default, branch_id, '3', '0', '167', '37', true, 0),
      (default, branch_id, '3', '0', '167', '36', true, 0),
      (default, branch_id, '3', '0', '166', '18', true, 0),
      (default, branch_id, '3', '0', '166', '17', true, 0),
      (default, branch_id, '3', '0', '164', '16', true, 0),
      (default, branch_id, '3', '0', '161', '22', true, 0),
      (default, branch_id, '3', '0', '161', '19', true, 0),
      (default, branch_id, '3', '0', '158', '35', true, 0),
      (default, branch_id, '3', '0', '158', '23', true, 0),
      (default, branch_id, '3', '0', '156', '30', true, 0),
      (default, branch_id, '3', '0', '155', '23', true, 0),
      (default, branch_id, '3', '0', '154', '17', true, 0),
      (default, branch_id, '3', '0', '153', '19', true, 0),
      (default, branch_id, '3', '0', '153', '18', true, 0),
      (default, branch_id, '3', '0', '151', '27', true, 0),
      (default, branch_id, '3', '0', '150', '29', true, 0),
      (default, branch_id, '3', '0', '149', '18', true, 0),
      (default, branch_id, '3', '0', '147', '30', true, 0),
      (default, branch_id, '3', '0', '147', '25', true, 0),
      (default, branch_id, '3', '0', '147', '18', true, 0),
      (default, branch_id, '3', '0', '145', '19', true, 0),
      (default, branch_id, '3', '0', '143', '42', true, 0),
      (default, branch_id, '3', '0', '143', '32', true, 0),
      (default, branch_id, '3', '0', '143', '24', true, 0),
      (default, branch_id, '3', '0', '141', '39', true, 0),
      (default, branch_id, '3', '0', '140', '29', true, 0),
      (default, branch_id, '3', '0', '140', '20', true, 0),
      (default, branch_id, '3', '0', '139', '19', true, 0),
      (default, branch_id, '3', '0', '137', '40', true, 0),
      (default, branch_id, '3', '0', '137', '39', true, 0),
      (default, branch_id, '3', '0', '135', '23', true, 0),
      (default, branch_id, '3', '0', '135', '22', true, 0),
      (default, branch_id, '3', '0', '134', '23', true, 0),
      (default, branch_id, '3', '0', '131', '34', true, 0),
      (default, branch_id, '3', '0', '130', '23', true, 0),
      (default, branch_id, '3', '0', '130', '22', true, 0),
      (default, branch_id, '3', '0', '128', '15', true, 0),
      (default, branch_id, '3', '0', '125', '20', true, 0),
      (default, branch_id, '3', '0', '125', '19', true, 0),
      (default, branch_id, '3', '0', '125', '15', true, 0),
      (default, branch_id, '3', '0', '122', '97', true, 0),
      (default, branch_id, '3', '0', '121', '31', true, 0),
      (default, branch_id, '3', '0', '120', '14', true, 0),
      (default, branch_id, '3', '0', '118', '67', true, 0),
      (default, branch_id, '3', '0', '118', '66', true, 0),
      (default, branch_id, '3', '0', '117', '20', true, 0),
      (default, branch_id, '3', '0', '115', '21', true, 0),
      (default, branch_id, '3', '0', '115', '20', true, 0),
      (default, branch_id, '3', '0', '115', '19', true, 0),
      (default, branch_id, '3', '0', '113', '18', true, 0),
      (default, branch_id, '3', '0', '113', '17', true, 0),
      (default, branch_id, '3', '0', '111', '26', true, 0),
      (default, branch_id, '3', '0', '111', '25', true, 0),
      (default, branch_id, '3', '0', '110', '29', true, 0),
      (default, branch_id, '3', '0', '108', '37', true, 0),
      (default, branch_id, '3', '0', '108', '36', true, 0),
      (default, branch_id, '3', '0', '107', '38', true, 0),
      (default, branch_id, '3', '0', '107', '37', true, 0),
      (default, branch_id, '3', '0', '106', '101', true, 0),
      (default, branch_id, '3', '0', '106', '60', true, 0),
      (default, branch_id, '3', '0', '105', '46', true, 0),
      (default, branch_id, '3', '0', '105', '45', true, 0),
      (default, branch_id, '3', '0', '105', '40', true, 0),
      (default, branch_id, '3', '0', '105', '31', true, 0),
      (default, branch_id, '3', '0', '103', '21', true, 0),
      (default, branch_id, '3', '0', '102', '12', true, 0),
      (default, branch_id, '3', '0', '102', '11', true, 0),
      (default, branch_id, '3', '0', '100', '16', true, 0),
      (default, branch_id, '3', '0', '99', '21', true, 0),
      (default, branch_id, '3', '0', '97', '26', true, 0),
      (default, branch_id, '3', '0', '96', '30', true, 0),
      (default, branch_id, '3', '0', '95', '16', true, 0),
      (default, branch_id, '3', '0', '95', '15', true, 0),
      (default, branch_id, '3', '0', '93', '20', true, 0),
      (default, branch_id, '3', '0', '92', '51', true, 0),
      (default, branch_id, '3', '0', '91', '36', true, 0),
      (default, branch_id, '3', '0', '91', '32', true, 0),
      (default, branch_id, '3', '0', '91', '31', true, 0),
      (default, branch_id, '3', '0', '90', '45', true, 0),
      (default, branch_id, '3', '0', '89', '43', true, 0),
      (default, branch_id, '3', '0', '89', '38', true, 0),
      (default, branch_id, '3', '0', '88', '30', true, 0),
      (default, branch_id, '3', '0', '88', '29', true, 0),
      (default, branch_id, '3', '0', '88', '28', true, 0),
      (default, branch_id, '3', '0', '87', '28', true, 0),
      (default, branch_id, '3', '0', '86', '19', true, 0),
      (default, branch_id, '3', '0', '85', '25', true, 0),
      (default, branch_id, '3', '0', '84', '46', true, 0),
      (default, branch_id, '3', '0', '84', '35', true, 0),
      (default, branch_id, '3', '0', '83', '37', true, 0),
      (default, branch_id, '3', '0', '82', '40', true, 0),
      (default, branch_id, '3', '0', '82', '24', true, 0),
      (default, branch_id, '3', '0', '81', '30', true, 0),
      (default, branch_id, '3', '0', '80', '36', true, 0),
      (default, branch_id, '3', '0', '79', '21', true, 0),
      (default, branch_id, '3', '0', '78', '68', true, 0),
      (default, branch_id, '3', '0', '77', '89', true, 0),
      (default, branch_id, '3', '0', '77', '45', true, 0),
      (default, branch_id, '3', '0', '76', '73', true, 0),
      (default, branch_id, '3', '0', '75', '104', true, 0),
      (default, branch_id, '3', '0', '75', '70', true, 0),
      (default, branch_id, '3', '0', '75', '37', true, 0),
      (default, branch_id, '3', '0', '74', '76', true, 0),
      (default, branch_id, '3', '0', '74', '51', true, 0),
      (default, branch_id, '3', '0', '73', '50', true, 0),
      (default, branch_id, '3', '0', '72', '70', true, 0),
      (default, branch_id, '3', '0', '72', '60', true, 0),
      (default, branch_id, '3', '0', '71', '89', true, 0),
      (default, branch_id, '3', '0', '71', '77', true, 0),
      (default, branch_id, '3', '0', '71', '63', true, 0),
      (default, branch_id, '3', '0', '70', '61', true, 0),
      (default, branch_id, '3', '0', '70', '50', true, 0),
      (default, branch_id, '3', '0', '70', '33', true, 0),
      (default, branch_id, '3', '0', '69', '35', true, 0),
      (default, branch_id, '3', '0', '68', '61', true, 0),
      (default, branch_id, '3', '0', '67', '74', true, 0),
      (default, branch_id, '3', '0', '67', '54', true, 0),
      (default, branch_id, '3', '0', '67', '43', true, 0),
      (default, branch_id, '3', '0', '66', '60', true, 0),
      (default, branch_id, '3', '0', '65', '91', true, 0),
      (default, branch_id, '3', '0', '65', '80', true, 0);
  end if;

end$$;