extends Node
## Autoload: EventBus
## Central signal hub decoupling all gameplay, economy, meta, and UI systems.

# Economy & Resources
signal money_changed(new_amount: float, delta: float)
signal fuel_changed(current_liters: float, max_liters: float)
signal fuel_empty()
signal fuel_restocked(added_liters: float, cost: float)
signal market_price_changed(multiplier: float, effective_price: float)
signal badges_changed(new_badges: int, delta: int)
signal revenue_earned(amount: float, world_pos: Vector2, source: String)

# Upgrades & Staff
signal upgrade_purchased(upgrade_id: String, new_level: int, levels_added: int, total_cost: float)
signal staff_updated()
signal staff_hero_hired(hero_id: String, cost: float)
signal staff_hero_upgraded(hero_id: String, new_level: int, cost: float)
signal staff_tea_served(hero_id: String, fever_duration: float)
signal staff_stamina_changed(hero_id: String, stamina_pct: float, is_thirsty: bool, fever_sec: float)
signal tea_bar_upgraded(new_level: int, cost: float)
signal store_shelf_updated(shelf_id: String, new_level: int)
signal store_land_expanded(new_level: int, cost: float)
signal featured_shelf_changed(shelf_id: String)
signal visual_upgrade_changed(visual_hook: String, new_level: int)

# Vehicles & Pumping
signal vehicle_spawned(vehicle_id: String)
signal vehicle_served(vehicle_id: String, liters: float, earnings: float, is_vip: bool, world_pos: Vector2)
signal vehicle_left_angry(vehicle_id: String, reason: String, world_pos: Vector2)
signal cash_ready_to_collect(pump_index: int, amount: float, world_pos: Vector2)
signal cash_collected(amount: float, world_pos: Vector2)
signal vip_tapped(bonus_amount: float, world_pos: Vector2)
signal store_sale_completed(amount: float, world_pos: Vector2)
signal parking_fee_paid(slot_index: int, hours: int, amount: float, world_pos: Vector2)
signal car_wash_completed(amount: float, world_pos: Vector2)
signal tire_garage_completed(service_type: String, amount: float, world_pos: Vector2)
signal ev_charge_completed(bay_index: int, amount: float, world_pos: Vector2)

# Events
signal event_started(event_id: String, duration_sec: float)
signal event_ended(event_id: String)
signal event_progress_updated(event_id: String, remaining_sec: float, extra_info: Dictionary)
signal inspector_resolved(passed: bool, delta_money: float)
signal rush_combo_changed(combo: int, target: int, rush_remaining: float, rush_duration: float)
signal rush_hour_started(duration_sec: float)
signal rush_hour_ended()
signal broken_car_dragging(is_dragging: bool)

# Meta: Prestige, Missions, Offline, Tutorial, City Branches
signal prestige_completed(badges_earned: int, total_badges: int)
signal prestige_skill_purchased(skill_id: String, new_level: int)
signal branch_unlocked(branch_id: String, cost: float)
signal branch_upgraded(branch_id: String, new_level: int, cost: float)
signal active_branch_changed(branch_id: String)
signal branch_income_tick(total_branch_income: float)
signal mission_completed(mission_id: String)
signal mission_claimed(mission_id: String, reward_type: String, reward_amount: float)
signal offline_earnings_ready(away_seconds: float, base_earnings: float)
signal tutorial_step_changed(step_index: int)

# Juice & FX
signal screen_shake_requested(intensity: float, duration: float)
signal floating_text_requested(text: String, world_pos: Vector2, color: Color)
signal speech_bubble_requested(text: String, world_pos: Vector2, accent_color: Color)
signal coin_burst_requested(world_pos: Vector2, count: int)
signal day_night_updated(time_of_day: float, is_night: bool)

# Settings, Save, Monetization
signal language_changed(lang: String)
signal settings_changed()
signal game_saved(success: bool)
signal game_loaded(success: bool)
signal ad_boost_changed(remaining_sec: float)
signal mock_ad_requested(placement: String, callback: Callable)

# Portrait UI Navigation & Scene Interactions
signal ui_tab_selected(tab_id: String)
signal ui_zone_filter_selected(zone_id: String)
signal ui_bulk_mode_changed(mode: int)
signal ui_building_tapped(building_id: String)
signal ui_staff_tapped(hero_id: String)
signal ui_scene_tapped()
signal ui_fuel_popup_requested()
signal ui_settings_requested()
signal ui_city_map_requested()
signal ui_ad_boost_requested()
signal ui_prestige_requested()
signal ui_debug_requested()
signal ui_event_banner_requested(icon_name: String, text: String, action_text: String, action_type: String, is_urgent: bool)
signal ui_event_banner_hidden()
signal ui_event_banner_action_pressed(action_type: String)
signal ui_bottom_sheet_height_changed(height_px: float, expanded: bool)
signal ui_money_target_updated(screen_pos: Vector2)
signal ui_fame_popup_requested()
signal reputation_changed(score: int, tier_index: int, leveled_up: bool)

# Rival Competition System
signal rival_state_changed(branch_id: String, market_share: float)
signal rival_action_telegraphed(branch_id: String, rival_name: String, action_id: String, countdown_sec: float)
signal rival_action_executed(branch_id: String, rival_name: String, action_id: String)
signal rival_bought_out(branch_id: String, rival_name: String)
signal vehicle_defected_to_rival(vehicle_id: String, reason: String, world_pos: Vector2)
signal ui_rival_panel_requested()
