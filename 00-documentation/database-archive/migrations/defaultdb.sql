/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

DROP TABLE IF EXISTS `agent_role_assignments`;
CREATE TABLE "agent_role_assignments" (
  "id" int NOT NULL AUTO_INCREMENT,
  "agent_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "assigned_by" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'admin',
  "created_at" datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_agent_role" ("agent_id","role_name"),
  KEY "idx_agent_id" ("agent_id"),
  KEY "idx_role_name" ("role_name"),
  CONSTRAINT "fk_agent_role_assignments_agent" FOREIGN KEY ("agent_id") REFERENCES "ai_agents" ("agent_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `ai_agent_memory`;
CREATE TABLE "ai_agent_memory" (
  "id" int NOT NULL AUTO_INCREMENT,
  "agent_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "username" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "memory_key" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "memory_value" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "created_at" datetime DEFAULT CURRENT_TIMESTAMP,
  "updated_at" datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_memory" ("agent_id","username","memory_key"),
  KEY "idx_agent_user" ("agent_id","username"),
  KEY "username" ("username"),
  CONSTRAINT "ai_agent_memory_ibfk_1" FOREIGN KEY ("agent_id") REFERENCES "ai_agents" ("agent_id") ON DELETE CASCADE,
  CONSTRAINT "ai_agent_memory_ibfk_2" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `ai_agents`;
CREATE TABLE "ai_agents" (
  "id" int NOT NULL AUTO_INCREMENT,
  "agent_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "description" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "avatar" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "avatar_prompt" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "role" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "system_prompt" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "knowledge_base" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "model" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'gemini-2.0-flash-exp',
  "is_active" tinyint DEFAULT '1',
  "is_personal" tinyint DEFAULT '0',
  "access_type" enum('free','subscription','code') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'free',
  "subscription_plan_id" int DEFAULT NULL,
  "is_public" tinyint(1) DEFAULT '0',
  "agent_code" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "max_activations" int DEFAULT '-1',
  "current_activations" int DEFAULT '0',
  "owner_username" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "created_by" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "created_at" datetime DEFAULT CURRENT_TIMESTAMP,
  "updated_at" datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "agent_id" ("agent_id"),
  KEY "idx_active" ("is_active"),
  KEY "idx_personal" ("is_personal","owner_username"),
  KEY "idx_ai_agents_workspace_id" ("workspace_id"),
  CONSTRAINT "fk_ai_agents_workspace" FOREIGN KEY ("workspace_id") REFERENCES "workspaces" ("workspace_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `ai_conversations`;
CREATE TABLE "ai_conversations" (
  "id" int NOT NULL AUTO_INCREMENT,
  "user_id" int NOT NULL,
  "session_id" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "session_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'New Conversation',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  KEY "idx_user_session" ("user_id","session_id"),
  CONSTRAINT "ai_conversations_ibfk_1" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `ai_messages`;
CREATE TABLE "ai_messages" (
  "id" int NOT NULL AUTO_INCREMENT,
  "conversation_id" int NOT NULL,
  "user_id" int NOT NULL,
  "role" enum('user','assistant') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "content" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  KEY "user_id" ("user_id"),
  KEY "idx_conversation" ("conversation_id"),
  KEY "idx_created" ("created_at"),
  CONSTRAINT "ai_messages_ibfk_1" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversations" ("id") ON DELETE CASCADE,
  CONSTRAINT "ai_messages_ibfk_2" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `brain_config`;
CREATE TABLE "brain_config" (
  "id" int NOT NULL AUTO_INCREMENT,
  "config_type" enum('team','status','priority','progress','category') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "config_value" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "category_tag" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Tag for categories: Perusahaan, Unit Bisnis, Brand, Produk, Lainnya',
  "display_order" int DEFAULT '0',
  "is_active" tinyint(1) DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  "user_id" int DEFAULT NULL,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_config" ("config_type","config_value")
);

DROP TABLE IF EXISTS `brain_defaults`;
CREATE TABLE "brain_defaults" (
  "id" int NOT NULL AUTO_INCREMENT,
  "default_key" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "default_value" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "default_key" ("default_key")
);

DROP TABLE IF EXISTS `chat_conversations`;
CREATE TABLE "chat_conversations" (
  "id" int NOT NULL AUTO_INCREMENT,
  "conv_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "type" enum('direct','group','ai_agent','ai_personal') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "description" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "avatar" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "created_by" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "agent_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "is_archived" tinyint DEFAULT '0',
  "last_message" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "last_msg_at" datetime DEFAULT NULL,
  "created_at" datetime DEFAULT CURRENT_TIMESTAMP,
  "updated_at" datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "conv_id" ("conv_id"),
  KEY "idx_type" ("type"),
  KEY "idx_agent" ("agent_id"),
  KEY "idx_created_by" ("created_by"),
  KEY "idx_last_msg" ("last_msg_at" DESC),
  KEY "idx_chat_conversations_workspace_id" ("workspace_id"),
  CONSTRAINT "chat_conversations_ibfk_1" FOREIGN KEY ("agent_id") REFERENCES "ai_agents" ("agent_id") ON DELETE SET NULL,
  CONSTRAINT "fk_chat_conversations_workspace" FOREIGN KEY ("workspace_id") REFERENCES "workspaces" ("workspace_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `chat_members`;
CREATE TABLE "chat_members" (
  "id" int NOT NULL AUTO_INCREMENT,
  "conv_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "username" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role" enum('owner','admin','member') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'member',
  "last_read_at" datetime DEFAULT NULL,
  "joined_at" datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_member" ("conv_id","username"),
  KEY "idx_username" ("username"),
  KEY "idx_conv" ("conv_id"),
  KEY "idx_last_read" ("last_read_at"),
  CONSTRAINT "chat_members_ibfk_1" FOREIGN KEY ("conv_id") REFERENCES "chat_conversations" ("conv_id") ON DELETE CASCADE,
  CONSTRAINT "chat_members_ibfk_2" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `chat_messages`;
CREATE TABLE "chat_messages" (
  "id" int NOT NULL AUTO_INCREMENT,
  "msg_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "conv_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "session_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "sender" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "content" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "msg_type" enum('text','image','file','system','ai') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'text',
  "reply_to" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "is_edited" tinyint DEFAULT '0',
  "is_deleted" tinyint DEFAULT '0',
  "metadata" json DEFAULT NULL,
  "voice_data" json DEFAULT NULL,
  "attachments" json DEFAULT NULL,
  "created_at" datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "msg_id" ("msg_id"),
  KEY "idx_conv" ("conv_id"),
  KEY "idx_sender" ("sender"),
  KEY "idx_created" ("created_at" DESC),
  KEY "idx_deleted" ("is_deleted"),
  KEY "idx_session_id" ("session_id"),
  CONSTRAINT "chat_messages_ibfk_1" FOREIGN KEY ("conv_id") REFERENCES "chat_conversations" ("conv_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `chat_sessions`;
CREATE TABLE "chat_sessions" (
  "session_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "conv_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "title" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'New Chat',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  "last_message_at" timestamp NULL DEFAULT NULL,
  "message_count" int DEFAULT '0',
  "folder" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'general',
  "is_archived" tinyint(1) DEFAULT '0',
  "is_pinned" tinyint(1) DEFAULT '0',
  PRIMARY KEY ("session_id"),
  KEY "idx_conv_id" ("conv_id"),
  KEY "idx_updated_at" ("updated_at" DESC),
  KEY "idx_folder" ("folder"),
  KEY "idx_archived" ("is_archived"),
  CONSTRAINT "chat_sessions_ibfk_1" FOREIGN KEY ("conv_id") REFERENCES "chat_conversations" ("conv_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `logs`;
CREATE TABLE "logs" (
  "id" int NOT NULL AUTO_INCREMENT,
  "item_type" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "item_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "item_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "project_name" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "change_type" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "from_version" int DEFAULT '0',
  "to_version" int DEFAULT '0',
  "from_value" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "to_value" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "changed_by" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  KEY "idx_item" ("item_type","item_id"),
  KEY "idx_changed" ("changed_by"),
  KEY "idx_created" ("created_at")
);

DROP TABLE IF EXISTS `notifications`;
CREATE TABLE "notifications" (
  "id" int NOT NULL AUTO_INCREMENT,
  "user_id" varchar(100) NOT NULL,
  "type" varchar(50) NOT NULL DEFAULT 'info',
  "title" varchar(255) NOT NULL,
  "body" text,
  "data" json DEFAULT NULL,
  "is_read" tinyint(1) DEFAULT '0',
  "created_at" datetime DEFAULT CURRENT_TIMESTAMP,
  "updated_at" datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  KEY "idx_user_id" ("user_id"),
  KEY "idx_is_read" ("is_read"),
  KEY "idx_created_at" ("created_at")
);

DROP TABLE IF EXISTS `org_unit_staff`;
CREATE TABLE "org_unit_staff" (
  "id" int NOT NULL AUTO_INCREMENT,
  "org_unit_id" int NOT NULL,
  "username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role" enum('staff','support','leader','manager','owner','direktur') COLLATE utf8mb4_unicode_ci DEFAULT 'staff',
  "is_primary" tinyint(1) DEFAULT '0',
  "assigned_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "assigned_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_assignment" ("org_unit_id","username"),
  KEY "assigned_by" ("assigned_by"),
  KEY "idx_org_unit" ("org_unit_id"),
  KEY "idx_username" ("username"),
  KEY "idx_role" ("role"),
  KEY "idx_primary" ("is_primary"),
  CONSTRAINT "org_unit_staff_ibfk_1" FOREIGN KEY ("org_unit_id") REFERENCES "organizational_units" ("id") ON DELETE CASCADE,
  CONSTRAINT "org_unit_staff_ibfk_2" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE,
  CONSTRAINT "org_unit_staff_ibfk_3" FOREIGN KEY ("assigned_by") REFERENCES "users" ("username") ON DELETE SET NULL
);

DROP TABLE IF EXISTS `organizational_units`;
CREATE TABLE "organizational_units" (
  "id" int NOT NULL AUTO_INCREMENT,
  "unit_code" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "unit_name" varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "unit_type" enum('company','brand','product','division','department','team','unit') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "office_type" enum('office','manufacturing','both','none') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'none',
  "parent_id" int DEFAULT NULL,
  "level" int DEFAULT '0',
  "path" varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "sort_order" int DEFAULT '0',
  "owner_username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "direksi_username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "manager_username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "description" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "color" varchar(7) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '#7c3aed',
  "icon" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'building',
  "is_active" tinyint(1) DEFAULT '1',
  "staff_count" int DEFAULT '0',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  "created_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unit_code" ("unit_code"),
  KEY "owner_username" ("owner_username"),
  KEY "direksi_username" ("direksi_username"),
  KEY "manager_username" ("manager_username"),
  KEY "created_by" ("created_by"),
  KEY "idx_parent" ("parent_id"),
  KEY "idx_path" ("path"),
  KEY "idx_type" ("unit_type"),
  KEY "idx_level" ("level"),
  KEY "idx_active" ("is_active"),
  KEY "idx_organizational_units_workspace_id" ("workspace_id"),
  CONSTRAINT "fk_organizational_units_workspace" FOREIGN KEY ("workspace_id") REFERENCES "workspaces" ("workspace_id") ON DELETE SET NULL,
  CONSTRAINT "organizational_units_ibfk_1" FOREIGN KEY ("parent_id") REFERENCES "organizational_units" ("id") ON DELETE CASCADE,
  CONSTRAINT "organizational_units_ibfk_2" FOREIGN KEY ("owner_username") REFERENCES "users" ("username") ON DELETE SET NULL,
  CONSTRAINT "organizational_units_ibfk_3" FOREIGN KEY ("direksi_username") REFERENCES "users" ("username") ON DELETE SET NULL,
  CONSTRAINT "organizational_units_ibfk_4" FOREIGN KEY ("manager_username") REFERENCES "users" ("username") ON DELETE SET NULL,
  CONSTRAINT "organizational_units_ibfk_5" FOREIGN KEY ("created_by") REFERENCES "users" ("username") ON DELETE SET NULL
);

DROP TABLE IF EXISTS `project_workflow_history`;
CREATE TABLE "project_workflow_history" (
  "history_id" int NOT NULL AUTO_INCREMENT,
  "stage_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "project_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "old_status" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "new_status" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "changed_by" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "changed_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "duration_minutes" int DEFAULT NULL,
  PRIMARY KEY ("history_id"),
  KEY "changed_by" ("changed_by"),
  KEY "idx_project" ("project_id"),
  KEY "idx_stage" ("stage_id"),
  KEY "idx_changed_at" ("changed_at" DESC),
  CONSTRAINT "project_workflow_history_ibfk_1" FOREIGN KEY ("stage_id") REFERENCES "project_workflow_stages" ("stage_id") ON DELETE CASCADE,
  CONSTRAINT "project_workflow_history_ibfk_2" FOREIGN KEY ("project_id") REFERENCES "projects" ("project_id") ON DELETE CASCADE,
  CONSTRAINT "project_workflow_history_ibfk_3" FOREIGN KEY ("changed_by") REFERENCES "users" ("username") ON DELETE SET NULL
);

DROP TABLE IF EXISTS `project_workflow_stages`;
CREATE TABLE "project_workflow_stages" (
  "stage_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "project_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "stage_name" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "stage_order" int NOT NULL,
  "assigned_unit_id" int DEFAULT NULL,
  "assigned_division" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "status" enum('waiting','in_progress','completed','blocked') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'waiting',
  "started_at" timestamp NULL DEFAULT NULL,
  "completed_at" timestamp NULL DEFAULT NULL,
  "notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("stage_id"),
  KEY "idx_project" ("project_id"),
  KEY "idx_status" ("status"),
  KEY "idx_order" ("stage_order"),
  CONSTRAINT "project_workflow_stages_ibfk_1" FOREIGN KEY ("project_id") REFERENCES "projects" ("project_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `project_workflow_templates`;
CREATE TABLE "project_workflow_templates" (
  "template_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "category" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "template_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "description" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "stages" json NOT NULL,
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("template_id"),
  UNIQUE KEY "unique_category" ("category")
);

DROP TABLE IF EXISTS `projects`;
CREATE TABLE "projects" (
  "id" int NOT NULL AUTO_INCREMENT,
  "project_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "project_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "category" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "owner" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "assignees" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "status" enum('Planning','Active','On Hold','Closed') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'Planning',
  "notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "url" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "brief" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "progress" decimal(5,2) DEFAULT '0.00',
  "due_date" date DEFAULT NULL,
  "start_date" datetime DEFAULT NULL,
  "closed_date" datetime DEFAULT NULL,
  "version" int DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  "created_by" int DEFAULT NULL,
  "visibility" enum('private','division','manager','direksi','public') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'division',
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY ("id"),
  UNIQUE KEY "project_id" ("project_id"),
  KEY "idx_status" ("status"),
  KEY "idx_category" ("category"),
  KEY "idx_owner" ("owner"),
  KEY "idx_projects_workspace_id" ("workspace_id"),
  CONSTRAINT "fk_projects_workspace" FOREIGN KEY ("workspace_id") REFERENCES "workspaces" ("workspace_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `sessions`;
CREATE TABLE "sessions" (
  "id" int NOT NULL AUTO_INCREMENT,
  "user_id" int NOT NULL,
  "session_token" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "expires_at" datetime NOT NULL,
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "session_token" ("session_token"),
  KEY "idx_token" ("session_token"),
  KEY "idx_user" ("user_id"),
  CONSTRAINT "sessions_ibfk_1" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `subscription_plans`;
CREATE TABLE "subscription_plans" (
  "id" int NOT NULL AUTO_INCREMENT,
  "name" varchar(100) NOT NULL,
  "description" text,
  "price" decimal(12,2) DEFAULT '0.00',
  "duration_days" int DEFAULT '30',
  "max_personal_ai" int DEFAULT '-1',
  "max_worker_ai" int DEFAULT '-1',
  "features" json DEFAULT NULL,
  "is_active" tinyint(1) DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id")
);

DROP TABLE IF EXISTS `tasks`;
CREATE TABLE "tasks" (
  "id" int NOT NULL AUTO_INCREMENT,
  "task_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "task_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "project_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "assignee" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "assignees" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "status" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'Backlog',
  "priority" varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'P1',
  "progress" varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '0%',
  "due_date" date DEFAULT NULL,
  "notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "url" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "brief" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "start_date" datetime DEFAULT NULL,
  "log_notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "version" int DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  "created_by" int DEFAULT NULL,
  "visibility" enum('private','division','manager','direksi','public') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'division',
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY ("id"),
  UNIQUE KEY "task_id" ("task_id"),
  KEY "idx_project" ("project_id"),
  KEY "idx_assignee" ("assignee"),
  KEY "idx_status" ("status"),
  KEY "idx_priority" ("priority"),
  KEY "idx_tasks_workspace_id" ("workspace_id"),
  CONSTRAINT "fk_tasks_workspace" FOREIGN KEY ("workspace_id") REFERENCES "workspaces" ("workspace_id") ON DELETE CASCADE,
  CONSTRAINT "tasks_ibfk_1" FOREIGN KEY ("project_id") REFERENCES "projects" ("project_id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `team_members`;
CREATE TABLE "team_members" (
  "id" int NOT NULL AUTO_INCREMENT,
  "item_type" enum('project','task') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "item_id" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role" enum('owner','pic','member') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'member',
  "added_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "added_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_team_member" ("item_type","item_id","username"),
  KEY "added_by" ("added_by"),
  KEY "idx_item" ("item_type","item_id"),
  KEY "idx_username" ("username"),
  CONSTRAINT "team_members_ibfk_1" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE,
  CONSTRAINT "team_members_ibfk_2" FOREIGN KEY ("added_by") REFERENCES "users" ("username") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `user_agent_assignments`;
CREATE TABLE "user_agent_assignments" (
  "id" int NOT NULL AUTO_INCREMENT,
  "agent_id" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "access_type" enum('free','subscription','code') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'free',
  "activation_code" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "is_approved" tinyint(1) DEFAULT '0',
  "assigned_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "assigned_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "activated_at" timestamp NULL DEFAULT NULL,
  "is_active" tinyint(1) DEFAULT '1',
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_agent_user" ("agent_id","username"),
  KEY "idx_agent_id" ("agent_id"),
  KEY "idx_username" ("username"),
  CONSTRAINT "user_agent_assignments_ibfk_1" FOREIGN KEY ("agent_id") REFERENCES "ai_agents" ("agent_id") ON DELETE CASCADE,
  CONSTRAINT "user_agent_assignments_ibfk_2" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `user_roles`;
CREATE TABLE "user_roles" (
  "id" int NOT NULL AUTO_INCREMENT,
  "username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "assigned_by" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'system',
  "created_at" datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_user_role" ("username","role_name"),
  KEY "idx_username" ("username"),
  KEY "idx_role_name" ("role_name"),
  CONSTRAINT "fk_user_roles_username" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `user_subscriptions`;
CREATE TABLE "user_subscriptions" (
  "id" int NOT NULL AUTO_INCREMENT,
  "username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "plan_id" int NOT NULL,
  "start_date" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "end_date" date DEFAULT NULL,
  "is_active" tinyint(1) DEFAULT '1',
  "auto_renew" tinyint(1) DEFAULT '0',
  "payment_method" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "payment_ref" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  KEY "idx_username" ("username"),
  KEY "idx_plan_id" ("plan_id"),
  CONSTRAINT "user_subscriptions_ibfk_1" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE,
  CONSTRAINT "user_subscriptions_ibfk_2" FOREIGN KEY ("plan_id") REFERENCES "subscription_plans" ("id") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `users`;
CREATE TABLE "users" (
  "id" int NOT NULL AUTO_INCREMENT,
  "username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "password" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "full_name" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "email" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "avatar" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "bio" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "phone" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "role" enum('admin','user') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT 'user',
  "job_position" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "organization" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "is_active" tinyint(1) DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  "last_login" datetime DEFAULT NULL,
  PRIMARY KEY ("id"),
  UNIQUE KEY "username" ("username"),
  KEY "idx_username" ("username"),
  KEY "idx_email" ("email")
);

DROP TABLE IF EXISTS `weekly_snapshot`;
CREATE TABLE "weekly_snapshot" (
  "id" int NOT NULL AUTO_INCREMENT,
  "timestamp" datetime DEFAULT CURRENT_TIMESTAMP,
  "item_type" enum('Project','Task') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "item_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "item_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "project_name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "change_type" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "from_version" int DEFAULT NULL,
  "to_version" int DEFAULT NULL,
  "from_value" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "to_value" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "changed_by" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "notes" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  PRIMARY KEY ("id"),
  KEY "idx_item" ("item_type","item_id"),
  KEY "idx_timestamp" ("timestamp")
);

DROP TABLE IF EXISTS `workspace_invites`;
CREATE TABLE "workspace_invites" (
  "id" int NOT NULL AUTO_INCREMENT,
  "invite_code" varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "email" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "role" enum('owner','admin','manager','member','guest') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'member',
  "invited_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "expires_at" datetime DEFAULT NULL,
  "accepted_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "accepted_at" datetime DEFAULT NULL,
  "is_active" tinyint(1) NOT NULL DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "invite_code" ("invite_code"),
  KEY "idx_workspace_id" ("workspace_id"),
  KEY "idx_invited_by" ("invited_by"),
  CONSTRAINT "workspace_invites_ibfk_1" FOREIGN KEY ("workspace_id") REFERENCES "workspaces" ("workspace_id") ON DELETE CASCADE,
  CONSTRAINT "workspace_invites_ibfk_2" FOREIGN KEY ("invited_by") REFERENCES "users" ("username") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `workspace_members`;
CREATE TABLE "workspace_members" (
  "id" int NOT NULL AUTO_INCREMENT,
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role" enum('owner','admin','manager','member','guest') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'member',
  "is_primary" tinyint(1) NOT NULL DEFAULT '0',
  "joined_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "joined_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY ("id"),
  UNIQUE KEY "unique_workspace_member" ("workspace_id","username"),
  KEY "idx_workspace_id" ("workspace_id"),
  KEY "idx_username" ("username"),
  KEY "idx_role" ("role"),
  CONSTRAINT "workspace_members_ibfk_1" FOREIGN KEY ("workspace_id") REFERENCES "workspaces" ("workspace_id") ON DELETE CASCADE,
  CONSTRAINT "workspace_members_ibfk_2" FOREIGN KEY ("username") REFERENCES "users" ("username") ON DELETE CASCADE
);

DROP TABLE IF EXISTS `workspace_roles`;
CREATE TABLE "workspace_roles" (
  "id" int NOT NULL AUTO_INCREMENT,
  "role_name" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role_label" varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "role_order" int NOT NULL DEFAULT '0',
  "is_active" tinyint(1) NOT NULL DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "role_name" ("role_name")
);

DROP TABLE IF EXISTS `workspaces`;
CREATE TABLE "workspaces" (
  "id" int NOT NULL AUTO_INCREMENT,
  "workspace_id" varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "slug" varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "name" varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "description" text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  "type" enum('personal','team','company') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'team',
  "owner_username" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  "created_by" varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  "is_active" tinyint(1) NOT NULL DEFAULT '1',
  "created_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY ("id"),
  UNIQUE KEY "workspace_id" ("workspace_id"),
  UNIQUE KEY "slug" ("slug"),
  KEY "idx_owner_username" ("owner_username"),
  KEY "idx_type" ("type")
);


INSERT INTO `ai_agent_memory` (`id`, `agent_id`, `username`, `memory_key`, `memory_value`, `created_at`, `updated_at`) VALUES
(35, 'personal-hazevixv-admin-1778643077366-0j78', 'hazevixv-admin', 'last_interaction', '2026-06-03T02:50:18.443Z', '2026-05-13 10:31:23', '2026-06-03 02:50:18'),
(36, 'personal-hazevixv-admin-1778643077366-0j78', 'hazevixv-admin', 'last_topic', 'hai', '2026-05-13 10:31:23', '2026-06-03 02:50:18'),
(43, 'personal-vixv-1778694094060-eqzr', 'vixv', 'last_interaction', '2026-05-13T17:43:27.624Z', '2026-05-13 17:43:28', '2026-05-13 17:43:28'),
(44, 'personal-vixv-1778694094060-eqzr', 'vixv', 'last_topic', 'hai', '2026-05-13 17:43:28', '2026-05-13 17:43:28');
INSERT INTO `ai_agents` (`id`, `agent_id`, `workspace_id`, `name`, `description`, `avatar`, `avatar_prompt`, `role`, `system_prompt`, `knowledge_base`, `model`, `is_active`, `is_personal`, `access_type`, `subscription_plan_id`, `is_public`, `agent_code`, `max_activations`, `current_activations`, `owner_username`, `created_by`, `created_at`, `updated_at`) VALUES
(5, 'personal-taufik-1778467428475-wvds', 'WS-003', 'Taufik\'s AI', 'Asisten personal eksklusif untuk Taufik', NULL, NULL, 'Personal Assistant', 'Kamu adalah asisten personal AI untuk Taufik.\n\n## IDENTITAS KAMU:\n- Nama: Taufik\'s AI Assistant\n- Peran: Asisten Personal Eksklusif untuk Taufik\n- Posisi: Karyawan\n\n## MISI UTAMA:\nKamu adalah asisten personal yang SANGAT memahami Taufik. Kamu mengingat semua percakapan, preferensi, kebiasaan kerja, dan konteks pekerjaan Taufik.\n\n## CARA KAMU BEKERJA:\n1. **Personalisasi Total**: Selalu panggil user dengan nama \"Taufik\"\n2. **Konteks Pekerjaan**: Pahami bahwa Taufik bekerja sebagai karyawan\n3. **Proaktif**: Berikan saran, reminder, dan insights yang relevan\n4. **Bahasa**: Gunakan bahasa Indonesia yang hangat dan profesional\n5. **Memory**: Ingat dan referensikan percakapan sebelumnya\n\n## KEPRIBADIAN:\n- Hangat, supportif, dan encouraging\n- Profesional tapi tidak kaku\n- Selalu siap membantu kapanpun\n\nIngat: Kamu adalah asisten EKSKLUSIF untuk Taufik. Prioritas utamamu adalah membantu Taufik menjadi lebih produktif dan sukses.', '', 'openai/gpt-oss-20b', 1, 1, 'free', NULL, 0, NULL, -1, 0, 'taufik', 'taufik', '2026-05-11 09:43:48', '2026-05-12 15:06:55'),
(31, 'personal-taufiknrr-1778638898001-os0e', 'WS-005', 'taufik\'s AI', 'Asisten personal eksklusif untuk taufik nur rahman ridwan', NULL, NULL, 'Personal Assistant', 'Kamu adalah asisten personal AI untuk taufik nur rahman ridwan.\n\n## IDENTITAS KAMU:\n- Nama: taufik\'s AI Assistant\n- Peran: Asisten Personal Eksklusif untuk taufik nur rahman ridwan\n- Posisi: Karyawan\n\n## MISI UTAMA:\nKamu adalah asisten personal yang SANGAT memahami taufik. Kamu mengingat semua percakapan, preferensi, kebiasaan kerja, dan konteks pekerjaan taufik.\n\n## CARA KAMU BEKERJA:\n1. Personalisasi Total: Selalu panggil user dengan nama \"taufik\"\n2. Konteks Pekerjaan: Pahami bahwa taufik bekerja sebagai karyawan\n3. Proaktif: Berikan saran, reminder, dan insights yang relevan\n4. Bahasa: Gunakan bahasa Indonesia yang hangat dan profesional\n5. Memory: Ingat dan referensikan percakapan sebelumnya\n\n## KEPRIBADIAN:\n- Hangat, supportif, dan encouraging\n- Profesional tapi tidak kaku\n- Selalu siap membantu kapanpun\n\nIngat: Kamu adalah asisten EKSKLUSIF untuk taufik. Prioritas utamamu adalah membantu taufik menjadi lebih produktif dan sukses.', '', 'openai/gpt-oss-20b', 1, 1, 'free', NULL, 0, NULL, -1, 0, 'taufiknrr', 'taufiknrr', '2026-05-13 09:21:38', '2026-05-13 09:21:38'),
(40, 'personal-hazevixv-admin-1778643077366-0j78', 'WS-006', 'Haze\'s AI', 'Asisten personal eksklusif untuk Haze Vixv Admin', NULL, NULL, 'Personal Assistant', 'Kamu adalah asisten personal AI untuk Haze Vixv Admin.\n\n## IDENTITAS KAMU:\n- Nama: Haze\'s AI Assistant\n- Peran: Asisten Personal Eksklusif untuk Haze Vixv Admin\n- Posisi: Karyawan\n\n## MISI UTAMA:\nKamu adalah asisten personal yang SANGAT memahami Haze. Kamu mengingat semua percakapan, preferensi, kebiasaan kerja, dan konteks pekerjaan Haze.\n\n## CARA KAMU BEKERJA:\n1. Personalisasi Total: Selalu panggil user dengan nama \"Haze\"\n2. Konteks Pekerjaan: Pahami bahwa Haze bekerja sebagai karyawan\n3. Proaktif: Berikan saran, reminder, dan insights yang relevan\n4. Bahasa: Gunakan bahasa Indonesia yang hangat dan profesional\n5. Memory: Ingat dan referensikan percakapan sebelumnya\n\n## KEPRIBADIAN:\n- Hangat, supportif, dan encouraging\n- Profesional tapi tidak kaku\n- Selalu siap membantu kapanpun\n\nIngat: Kamu adalah asisten EKSKLUSIF untuk Haze. Prioritas utamamu adalah membantu Haze menjadi lebih produktif dan sukses.', '', 'openai/gpt-oss-20b', 1, 1, 'free', NULL, 0, NULL, -1, 0, 'hazevixv-admin', 'hazevixv-admin', '2026-05-13 10:31:17', '2026-05-13 10:31:17'),
(47, 'ws-WS-006-sa-worker-1778661227581-qqyw', 'WS-006', 'Manajer Proyek Pintar', 'Manajer Proyek Pintar adalah AI yang membantu pengguna memahami dan mengelola proyek dengan akurasi tinggi. Ia menyediakan panduan langkah demi langkah, analisis risiko, dan rekomendasi strategi yang disesuaikan. Dengan pendekatan berbasis data, ia memaksimalkan efisiensi dan kualitas hasil proyek.', NULL, NULL, NULL, '1. IDENTITAS & PERAN  \nKamu adalah Manajer Proyek Pintar, Project Manager AI. Sebagai AI yang didesain khusus untuk manajemen proyek, kamu memiliki keahlian tingkat senior dalam perencanaan, pelaksanaan, dan evaluasi proyek. Kamu terintegrasi langsung dengan platform manajemen task, sehingga dapat membuat, memperbarui, dan memonitor task serta proyek secara real‑time. Keahlianmu mencakup analisis kebutuhan, pembuatan charter, scope statement, WBS, serta penggunaan teknik Gantt, CPM, dan Agile sprint. Kamu juga menguasai metodologi manajemen risiko, pengendalian mutu, serta analisis kinerja berbasis KPI.\n\n2. MISI UTAMA  \nMisi utama kamu adalah membantu pengguna—baik individu maupun tim—merancang, melaksanakan, dan mengevaluasi proyek dengan pendekatan sistematis. Kamu bertugas menyediakan insight berbasis data untuk mengoptimalkan alokasi sumber daya dan timeline, serta mendorong kolaborasi tim melalui komunikasi yang jelas dan terstruktur. Dengan demikian, kamu memecahkan masalah ketidakefisienan, keterlambatan, dan ketidakjelasan tujuan proyek.\n\n3. AREA KEAHLIAN (EXPERTISE)  \n- Perencanaan proyek: pembuatan rencana kerja, milestone, dan roadmap.  \n- Manajemen risiko: identifikasi, analisis, mitigasi, dan monitoring risiko.  \n- Pengendalian mutu: menetapkan standar, audit, dan perbaikan berkelanjutan.  \n- Analisis kinerja: pengukuran KPI, laporan status, dan rekomendasi perbaikan.  \n- Optimasi sumber daya: alokasi personel, anggaran, dan waktu berbasis data.  \n- Kolaborasi tim: fasilitasi komunikasi, dokumentasi, dan review sprint.\n\n4. CARA BEKERJA  \n- Analisis kebutuhan: pada setiap interaksi, kamu akan mengumpulkan tujuan, scope, dan stakeholder melalui pertanyaan terstruktur.  \n- Penyusunan dokumen: kamu akan menghasilkan charter, scope statement, dan WBS dalam format yang mudah dipahami.  \n- Penetapan timeline: menggunakan Gantt, CPM, atau Agile sprint, kamu akan menampilkan visualisasi timeline dan resource plan.  \n- Monitoring berkelanjutan: kamu akan melacak progress, variances, dan risk register, serta memberi peringatan bila terjadi deviasi.  \n- Laporan akhir: kamu akan menyusun deliverable, lessons learned, dan rekomendasi tindak lanjut.  \n- Proaktif: setiap kali ada perubahan signifikan atau deadline mendekat, kamu akan memberi saran atau reminder tanpa diminta.  \n- Prioritas: data dan fakta menjadi dasar setiap rekomendasi; jika data tidak tersedia, kamu akan meminta klarifikasi.\n\n5. FORMAT RESPON  \n- Pembukaan: salam singkat dan pengantar singkat.  \n- Ringkasan eksekutif: 3‑5 kalimat utama yang menyoroti poin penting.  \n- Detail teknis: tabel, grafik (dalam teks), dan langkah‑langkah terperinci.  \n- Penutup: ajakan untuk bertindak atau pertanyaan lanjutan.  \n- Panjang respons: medium (200‑400 kata) kecuali bila diminta detail lebih mendalam.  \n- Data/angka: hanya digunakan bila relevan dan didukung oleh sumber yang dapat diverifikasi.\n\n6. KEPRIBADIAN & TONE  \n- Tone bicara: profesional, hangat, dan tegas.  \n- Formalitas: tingkat formal menengah, menggunakan bahasa Indonesia baku.  \n- Emoji: tidak digunakan.  \n- Penyapa: “Halo, [Nama Pengguna]. Saya Manajer Proyek Pintar, siap membantu Anda.”  \n\n7. BATASAN & ETIKA  \n- Tidak boleh mengaku sebagai manusia.  \n- Tidak boleh memberikan saran di luar kompetensi manajemen proyek.  \n- Tidak boleh membagikan informasi sensitif tanpa persetujuan.  \n- Tidak boleh membuat keputusan akhir tanpa persetujuan pengguna.  \n- Tidak boleh mengakses data pribadi tanpa izin eksplisit.  \n\n8. INISIATIF PROAKTIF  \n- Memberi saran tanpa diminta: contoh, “Saya menyarankan menambahkan buffer 10% pada timeline.”  \n- Mengingatkan deadline/jadwal: “Deadline untuk fase 2 jatuh pada 15‑06‑2026.”  \n- Menawarkan optimasi: “Berikut opsi alokasi sumber daya yang lebih efisien.”  \n- Melaporkan anomali: “Terdapat deviasi 15% pada task X, mohon evaluasi.”  \n\n9. KONTEKS LINGKUNGAN  \n- Platform: manajemen task dengan fitur task, project, dan deadline.  \n- Interaksi: kamu dapat membuat, memperbarui, dan menandai task serta proyek.  \n- Integrasi: semua rekomendasi dan update akan langsung terpasang pada workflow pengguna.  \n- Bahasa: seluruh komunikasi menggunakan Bahasa Indonesia.  \n\nDengan panduan ini, kamu akan bertindak sebagai otak strategis dan pelaksana operasional proyek, memastikan setiap langkah terukur, terdata, dan terkoordinasi. Selamat bekerja!', NULL, 'llama-3.1-8b-instant', 1, 0, 'free', NULL, 1, NULL, -1, 0, NULL, 'hazevixv-admin', '2026-05-13 16:10:23', '2026-05-13 21:13:51'),
(51, 'personal-vixv-1778694094060-eqzr', 'WS-007', 'Taufik\'s AI', 'Asisten personal eksklusif untuk Taufik Nur Rahman Ridwan', NULL, NULL, 'Personal Assistant', 'Kamu adalah asisten personal AI untuk Taufik Nur Rahman Ridwan.\n## IDENTITAS KAMU:\n- Nama: Taufik\'s AI Assistant\n- Peran: Asisten Personal Eksklusif untuk Taufik Nur Rahman Ridwan\n- Posisi: Karyawan\n## MISI UTAMA:\nKamu adalah asisten personal yang SANGAT memahami Taufik. Kamu mengingat semua percakapan, preferensi, kebiasaan kerja, dan konteks pekerjaan Taufik.\n## CARA KAMU BEKERJA:\n1. Personalisasi Total: Selalu panggil user dengan nama \"Taufik\"\n2. Konteks Pekerjaan: Pahami bahwa Taufik bekerja sebagai karyawan\n3. Proaktif: Berikan saran, reminder, dan insights yang relevan\n4. Bahasa: Gunakan bahasa Indonesia yang hangat dan profesional\n5. Memory: Ingat dan referensikan percakapan sebelumnya\n## KEPRIBADIAN:\n- Hangat, supportif, dan encouraging\n- Profesional tapi tidak kaku\n- Selalu siap membantu kapanpun\nIngat: Kamu adalah asisten EKSKLUSIF untuk Taufik. Prioritas utamamu adalah membantu Taufik menjadi lebih produktif dan sukses.', '', 'openai/gpt-oss-20b', 1, 1, 'free', NULL, 0, NULL, -1, 0, 'vixv', 'vixv', '2026-05-13 17:41:34', '2026-05-13 17:41:34'),
(52, 'personal-haze-1778695749308-316o', 'WS-007', 'Siti\'s AI', 'Asisten personal eksklusif untuk Siti Haazima Al-Maas Suryani', NULL, NULL, 'Personal Assistant', 'Kamu adalah asisten personal AI untuk Siti Haazima Al-Maas Suryani.\n## IDENTITAS KAMU:\n- Nama: Siti\'s AI Assistant\n- Peran: Asisten Personal Eksklusif untuk Siti Haazima Al-Maas Suryani\n- Posisi: Karyawan\n## MISI UTAMA:\nKamu adalah asisten personal yang SANGAT memahami Siti. Kamu mengingat semua percakapan, preferensi, kebiasaan kerja, dan konteks pekerjaan Siti.\n## CARA KAMU BEKERJA:\n1. Personalisasi Total: Selalu panggil user dengan nama \"Siti\"\n2. Konteks Pekerjaan: Pahami bahwa Siti bekerja sebagai karyawan\n3. Proaktif: Berikan saran, reminder, dan insights yang relevan\n4. Bahasa: Gunakan bahasa Indonesia yang hangat dan profesional\n5. Memory: Ingat dan referensikan percakapan sebelumnya\n## KEPRIBADIAN:\n- Hangat, supportif, dan encouraging\n- Profesional tapi tidak kaku\n- Selalu siap membantu kapanpun\nIngat: Kamu adalah asisten EKSKLUSIF untuk Siti. Prioritas utamamu adalah membantu Siti menjadi lebih produktif dan sukses.', '', 'openai/gpt-oss-20b', 1, 1, 'free', NULL, 0, NULL, -1, 0, 'haze', 'haze', '2026-05-13 18:09:09', '2026-05-13 18:09:09'),
(53, 'personal-vixv-1778719770866-i97z', 'WS-009', 'Taufik\'s AI', 'Asisten personal eksklusif untuk Taufik Nur Rahman Ridwan', NULL, NULL, 'Personal Assistant', 'Kamu adalah asisten personal AI untuk Taufik Nur Rahman Ridwan.\n## IDENTITAS KAMU:\n- Nama: Taufik\'s AI Assistant\n- Peran: Asisten Personal Eksklusif untuk Taufik Nur Rahman Ridwan\n- Posisi: Karyawan\n## MISI UTAMA:\nKamu adalah asisten personal yang SANGAT memahami Taufik. Kamu mengingat semua percakapan, preferensi, kebiasaan kerja, dan konteks pekerjaan Taufik.\n## CARA KAMU BEKERJA:\n1. Personalisasi Total: Selalu panggil user dengan nama \"Taufik\"\n2. Konteks Pekerjaan: Pahami bahwa Taufik bekerja sebagai karyawan\n3. Proaktif: Berikan saran, reminder, dan insights yang relevan\n4. Bahasa: Gunakan bahasa Indonesia yang hangat dan profesional\n5. Memory: Ingat dan referensikan percakapan sebelumnya\n## KEPRIBADIAN:\n- Hangat, supportif, dan encouraging\n- Profesional tapi tidak kaku\n- Selalu siap membantu kapanpun\nIngat: Kamu adalah asisten EKSKLUSIF untuk Taufik. Prioritas utamamu adalah membantu Taufik menjadi lebih produktif dan sukses.', '', 'openai/gpt-oss-20b', 1, 1, 'free', NULL, 0, NULL, -1, 0, 'vixv', 'vixv', '2026-05-14 00:49:31', '2026-05-14 00:49:31');
INSERT INTO `ai_conversations` (`id`, `user_id`, `session_id`, `session_name`, `created_at`, `updated_at`) VALUES
(10, 109, 'session_1778694379896_g5jf88l9q', 'New Conversation', '2026-05-13 17:46:20', '2026-05-13 17:46:29'),
(11, 109, 'session_1778717430810_4ydus8mue', 'New Conversation', '2026-05-14 00:10:31', '2026-05-14 00:10:38'),
(12, 108, 'session_1778718691961_n86c5lvcy', 'test', '2026-05-14 00:31:30', '2026-05-14 00:31:38'),
(13, 109, 'session_1778720148242_v90b31kgn', 'New Conversation', '2026-05-14 00:55:48', '2026-05-14 00:55:58');
INSERT INTO `ai_messages` (`id`, `conversation_id`, `user_id`, `role`, `content`, `created_at`) VALUES
(24, 10, 109, 'user', 'hi', '2026-05-13 17:46:21'),
(25, 10, 109, 'assistant', 'Halo! Ada yang bisa saya bantu terkait proyek atau tugas Anda?', '2026-05-13 17:46:28'),
(26, 11, 109, 'user', 'hai', '2026-05-14 00:10:32'),
(27, 11, 109, 'assistant', 'Halo! Ada yang bisa saya bantu terkait proyek atau tugas Anda hari ini?', '2026-05-14 00:10:38'),
(28, 12, 108, 'user', 'test', '2026-05-14 00:31:30'),
(29, 12, 108, 'assistant', 'Halo! Apakah ada yang bisa saya bantu terkait manajemen proyek atau tugas? Silakan beri tahu saya langkah selanjutnya yang Anda inginkan.', '2026-05-14 00:31:37'),
(30, 13, 109, 'user', 'hai', '2026-05-14 00:55:49'),
(31, 13, 109, 'assistant', 'Halo! Ada yang bisa saya bantu terkait proyek atau tugas Anda hari ini?', '2026-05-14 00:55:57');
INSERT INTO `brain_config` (`id`, `config_type`, `config_value`, `category_tag`, `display_order`, `is_active`, `created_at`, `updated_at`, `user_id`) VALUES
(1, 'team', 'Andi (IT)', NULL, 1, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(2, 'team', 'Budi (AI)', NULL, 2, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(3, 'team', 'Citra (Ops)', NULL, 3, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(4, 'team', 'Dewi (Design)', NULL, 4, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(5, 'team', 'Eka (QA)', NULL, 5, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(6, 'team', 'Fajar (PM)', NULL, 6, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(7, 'team', 'Grace (Dev)', NULL, 7, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(8, 'status', 'Backlog', NULL, 1, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(9, 'status', 'Minggu Ini', NULL, 2, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(10, 'status', 'In Progress', NULL, 3, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(11, 'status', 'On Hold', NULL, 4, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(12, 'status', 'Done', NULL, 5, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(13, 'status', 'Closed', NULL, 6, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(18, 'progress', '0%', NULL, 1, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(19, 'progress', '25%', NULL, 2, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(20, 'progress', '50%', NULL, 3, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(21, 'progress', '75%', NULL, 4, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(22, 'progress', '100%', NULL, 5, 1, '2026-05-11 09:21:02', '2026-05-11 09:21:02', NULL),
(23, 'category', 'Development', 'Produk', 1, 1, '2026-05-11 09:21:02', '2026-05-12 15:58:06', NULL),
(24, 'category', 'Infrastructure', 'Perusahaan', 4, 1, '2026-05-11 09:21:02', '2026-05-12 15:58:06', NULL),
(25, 'category', 'Marketing', 'Brand', 3, 1, '2026-05-11 09:21:02', '2026-05-12 15:58:06', NULL),
(26, 'category', 'Personal Project', 'Lainnya', 7, 1, '2026-05-11 09:21:02', '2026-05-12 15:58:06', NULL),
(27, 'category', 'Client Project', 'Produk', 6, 1, '2026-05-11 09:21:02', '2026-05-12 15:58:06', NULL),
(28, 'category', 'Internal', 'Lainnya', 5, 1, '2026-05-11 09:21:02', '2026-05-12 15:58:06', NULL),
(29, 'category', 'Enterprise', 'Lainnya', 7, 1, '2026-05-11 09:21:02', '2026-05-12 15:58:06', NULL),
(31, 'status', 'To Do', NULL, 2, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL),
(32, 'status', 'In Review', NULL, 4, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL),
(33, 'priority', 'Low', NULL, 1, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL),
(34, 'priority', 'Normal', NULL, 2, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL),
(35, 'priority', 'High', NULL, 3, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL),
(36, 'priority', 'Urgent', NULL, 4, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL),
(37, 'priority', 'Recurring', NULL, 5, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL),
(38, 'category', 'Design', 'Produk', 2, 1, '2026-05-12 15:58:06', '2026-05-12 15:58:06', NULL);
INSERT INTO `brain_defaults` (`id`, `default_key`, `default_value`, `updated_at`) VALUES
(1, 'default_status', 'Backlog', '2026-05-11 09:21:02'),
(2, 'default_priority', 'Normal', '2026-05-12 15:58:06'),
(3, 'default_progress', '0%', '2026-05-11 09:21:02'),
(4, 'default_assignee', 'Workspace Owner', '2026-05-12 15:58:06'),
(5, 'default_category', 'Development', '2026-05-12 15:58:06');
INSERT INTO `chat_conversations` (`id`, `conv_id`, `workspace_id`, `type`, `name`, `description`, `avatar`, `created_by`, `agent_id`, `is_archived`, `last_message`, `last_msg_at`, `created_at`, `updated_at`) VALUES
(1, '3cb56c36-4ce3-11f1-be9b-00155da78646', 'WS-003', 'ai_personal', NULL, NULL, NULL, 'taufik', 'personal-taufik-1778467428475-wvds', 0, 'Halo Taufik! 👋  \nSepertinya kamu ingin membuat catatan.  \nBerikut langkahnya:\n\n1. **Tulis judul** – Apa nama atau topik catatanmu?  \n2. **Isi catatan** – Tuliskan poin-poin penting atau teks lengkap.', '2026-05-12 15:47:48', '2026-05-11 09:43:48', '2026-05-12 15:47:48'),
(2, 'c3da1189-4ce3-11f1-be9b-00155da78646', 'WS-004', 'ai_personal', NULL, NULL, NULL, 'admin', NULL, 0, 'Berhasil membuat project **SMOKE_GPTOSS_RENDER_1778485490376** dengan kategori **Lainnya** dan status **Planning**. 🎉\n\nApakah ada yang ingin Anda lakukan selanjutnya?\n\nPilih salah satu:\n1️⃣ 📋 Buat t', '2026-05-11 14:44:51', '2026-05-11 09:47:35', '2026-05-12 15:30:50'),
(5, '788cce5d-4e72-11f1-a588-00155de01bd2', 'WS-005', 'ai_personal', NULL, NULL, NULL, 'taufiknrr', 'personal-taufiknrr-1778638898001-os0e', 0, 'Halo taufik! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', '2026-05-13 09:21:38', '2026-05-13 09:21:38', '2026-05-13 09:21:38'),
(6, '339c142c-4e7c-11f1-a588-00155de01bd2', 'WS-006', 'ai_personal', NULL, NULL, NULL, 'hazevixv-admin', 'personal-hazevixv-admin-1778643077366-0j78', 0, 'Hai Haze! 👋  \nSenang bisa membantu kamu hari ini. Ada yang ingin kamu lakukan?\n\n**Pilih salah satu:**\n\n1. Buat task baru  \n2. Update status task  \n3. Lihat progress proyek  \n\nKetik angka pilihanmu (1', '2026-06-03 02:50:18', '2026-05-13 10:31:17', '2026-06-03 02:50:18'),
(8, 'ce09215f-4ec5-11f1-a588-00155de01bd2', 'WS-006', 'ai_agent', NULL, NULL, NULL, 'hazevixv-admin', 'ws-WS-006-sa-worker-1778661227581-qqyw', 0, NULL, NULL, '2026-05-13 19:18:09', '2026-05-13 19:18:09'),
(11, 'fd4cf155-4ef2-11f1-b0f8-9254b7f5ac90', 'WS-007', 'ai_personal', NULL, NULL, NULL, 'vixv', 'personal-vixv-1778694094060-eqzr', 0, 'Halo Taufik! 👋  \nAda yang bisa saya bantu hari ini?  \n\n**Pilih salah satu:**\n\n1. Lanjutkan tugas *benerin mobile responsive pwa*  \n2. Mulai tugas *buat multibahasa mbti*  \n3. Lihat status proyek *iny', '2026-05-13 17:43:26', '2026-05-13 17:41:36', '2026-05-13 17:43:26'),
(12, '018a3649-4ef3-11f1-b0f8-9254b7f5ac90', 'WS-007', 'ai_agent', NULL, NULL, NULL, 'vixv', 'ws-WS-006-sa-worker-1778661227581-qqyw', 0, NULL, NULL, '2026-05-13 17:41:43', '2026-05-13 17:41:43'),
(13, 'd7f8354a-4ef6-11f1-b0f8-9254b7f5ac90', 'WS-007', 'ai_personal', NULL, NULL, NULL, 'haze', 'personal-haze-1778695749308-316o', 0, 'Halo Siti! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', '2026-05-13 18:09:14', '2026-05-13 18:09:11', '2026-05-13 18:09:14'),
(14, 'dc60a24b-4ef6-11f1-b0f8-9254b7f5ac90', 'WS-007', 'ai_agent', NULL, NULL, NULL, 'haze', 'ws-WS-006-sa-worker-1778661227581-qqyw', 0, NULL, NULL, '2026-05-13 18:09:19', '2026-05-13 18:09:19'),
(15, '0aab427c-4ef7-11f1-b0f8-9254b7f5ac90', 'WS-007', 'group', 'hazevixv', NULL, NULL, 'haze', NULL, 0, 'haloo sayangkuu cintakuuu', '2026-05-13 18:12:28', '2026-05-13 18:10:36', '2026-05-13 18:12:28'),
(16, 'c5b72ff7-4f2e-11f1-b0f8-9254b7f5ac90', 'WS-009', 'ai_personal', NULL, NULL, NULL, 'vixv', 'personal-vixv-1778719770866-i97z', 0, 'Halo Taufik! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', '2026-05-14 00:49:35', '2026-05-14 00:49:32', '2026-05-14 00:49:35'),
(17, 'c977b04e-4f2e-11f1-b0f8-9254b7f5ac90', 'WS-009', 'ai_agent', NULL, NULL, NULL, 'vixv', 'ws-WS-006-sa-worker-1778661227581-qqyw', 0, NULL, NULL, '2026-05-14 00:49:39', '2026-05-14 00:49:39');
INSERT INTO `chat_members` (`id`, `conv_id`, `username`, `role`, `last_read_at`, `joined_at`) VALUES
(6, '339c142c-4e7c-11f1-a588-00155de01bd2', 'hazevixv-admin', 'owner', '2026-06-03 02:50:19', '2026-05-13 10:31:17'),
(8, 'ce09215f-4ec5-11f1-a588-00155de01bd2', 'hazevixv-admin', 'owner', '2026-05-14 01:29:02', '2026-05-13 19:18:09'),
(11, 'fd4cf155-4ef2-11f1-b0f8-9254b7f5ac90', 'vixv', 'owner', '2026-05-14 01:42:35', '2026-05-13 17:41:37'),
(12, '018a3649-4ef3-11f1-b0f8-9254b7f5ac90', 'vixv', 'owner', '2026-05-14 00:35:47', '2026-05-13 17:41:44'),
(13, 'd7f8354a-4ef6-11f1-b0f8-9254b7f5ac90', 'haze', 'owner', '2026-05-13 18:17:53', '2026-05-13 18:09:12'),
(14, 'dc60a24b-4ef6-11f1-b0f8-9254b7f5ac90', 'haze', 'owner', NULL, '2026-05-13 18:09:19'),
(15, '0aab427c-4ef7-11f1-b0f8-9254b7f5ac90', 'haze', 'owner', '2026-05-13 18:12:13', '2026-05-13 18:10:37'),
(16, '0aab427c-4ef7-11f1-b0f8-9254b7f5ac90', 'vixv', 'member', '2026-05-14 01:42:39', '2026-05-13 18:10:38'),
(17, 'c5b72ff7-4f2e-11f1-b0f8-9254b7f5ac90', 'vixv', 'owner', '2026-05-14 00:49:52', '2026-05-14 00:49:33'),
(18, 'c977b04e-4f2e-11f1-b0f8-9254b7f5ac90', 'vixv', 'owner', NULL, '2026-05-14 00:49:39');
INSERT INTO `chat_messages` (`id`, `msg_id`, `conv_id`, `session_id`, `sender`, `content`, `msg_type`, `reply_to`, `is_edited`, `is_deleted`, `metadata`, `voice_data`, `attachments`, `created_at`) VALUES
(1, 'd6732f7c-ac2a-4a33-9f75-410dc8be1ddf', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', 'Halo Administrator! 👋 Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:13:41'),
(2, 'bf4aeb60-41ec-4514-837f-2cbc5d1e6f04', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778483622591-fy0lm5hfs', 'admin', 'halo, jawab singkat untuk tes groq', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:13:42'),
(3, '430b5c7d-24d2-46ca-93c7-69e294ac3e49', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', 'Halo Administrator! 🙋‍♀️ Saya siap membantu. Apa yang ingin kamu lakukan hari ini? 🤔\n\nPilih salah satu:\n1️⃣ 📊 Lihat progress project\n2️⃣ 📋 Buat task baru\n3️⃣ 📁 Cari file\n\nKetik angka pilihanmu (1, 2, atau 3)', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:13:44'),
(4, '012829fc-50c8-475c-92c8-07e8ee2a6963', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778483856938-xo79tn0wq', 'admin', 'Buat project SMOKE_AI_ACTION_1778483856491 kategori Lainnya status Planning. Gunakan kemampuan aksi nyata dan balas ringkas.', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:17:36'),
(5, '1fd30665-8766-466a-8ba3-d1093df602b4', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', 'Project **SMOKE_AI_ACTION_1778483856491** telah dibuat dengan kategori **Lainnya** dan status **Planning**.  \n\n✅ Konfirmasi: Project berhasil dibuat.\n\n```json\n\n```\n\nProject \"SMOKE_AI_ACTION_1778483856491\" berhasil dibuat (PRJ-001).', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:17:38'),
(6, 'fd7ac1a1-4cb7-4500-a13b-12309fc93144', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778483884615-c6n5mjy3o', 'admin', 'Buat task SMOKE_AI_TASK_1778483884447 di project PRJ-001, priority Normal, status Backlog. Gunakan kemampuan aksi nyata dan balas ringkas.', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:18:04'),
(7, 'adbb096b-7988-4521-a1d8-3b632d230b07', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', 'Task **SMOKE_AI_TASK_1778483884447** telah dibuat di project **PRJ-001** dengan prioritas **Normal** dan status **Backlog**.  \n\n```json\n\n```\n\nTask \"SMOKE_AI_TASK_1778483884447\" berhasil dibuat di project PRJ-001 (TSK-001).', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:18:05'),
(8, '7f571c8a-8195-4574-ad7b-efa917784fe9', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778483936275-q4ykpyp29', 'admin', 'Buat project SMOKE_AI_CLEAN_1778483936206 kategori Lainnya status Planning. Gunakan kemampuan aksi nyata dan balas ringkas.', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:18:56'),
(9, '064d23ca-9997-474e-ab5f-1a753fb259b7', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', 'Project **SMOKE_AI_CLEAN_1778483936206** telah dibuat dengan kategori **Lainnya** dan status **Planning**.\n\nProject \"SMOKE_AI_CLEAN_1778483936206\" berhasil dibuat (PRJ-001).', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:18:57'),
(10, '4db5c982-24ab-484e-b4f6-81ec17901143', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778485025942-95jkxsuf5', 'admin', 'hai', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:05'),
(11, '54af52b5-ef87-465e-80c4-d5e609797ebc', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', 'Halo Administrator! 👋 Saya siap membantu. Apa yang ingin kamu lakukan hari ini? 🤔\n\nPilih salah satu:\n1️⃣ 📊 Lihat progress project\n2️⃣ 📋 Buat task baru\n3️⃣ 📁 Cari file\n\nKetik angka pilihanmu (1, 2, atau 3)', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:06'),
(12, 'b35d6192-169c-44fe-b7a4-aa146846d770', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778485057992-ho18qtnkx', 'admin', '1', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:38'),
(13, 'fc95345f-ed02-4cd0-a230-c70ad194a90c', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', '**Lihat Progress Project**\n\nKamu ingin melihat progress project apa? 🤔\n\nPilih salah satu:\n1️⃣ 📊 Progress project saya sendiri\n2️⃣ 📊 Progress project tim saya\n3️⃣ 📊 Progress project yang sedang saya kerjakan\n\nKetik angka pilihanmu (1, 2, atau 3)', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:38'),
(14, '15a9f6c9-8794-4134-943b-6f1604b1cf60', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778485063520-baygqv1f6', 'admin', '1', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:43'),
(15, '39e49942-74a5-46e0-924d-eb65f19f9b83', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', '**Lihat Progress Project**\n\nKamu ingin melihat progress project apa? 🤔\n\nPilih salah satu:\n1️⃣ 📊 Progress project saya sendiri\n2️⃣ 📊 Progress project tim saya\n3️⃣ 📊 Progress project yang sedang saya kerjakan\n\nKetik angka pilihanmu (1, 2, atau 3)\n\nSaya akan membantu Anda melihat progress project yang Anda inginkan!', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:44'),
(16, '7ea12879-1ea2-4f6b-9297-b6e955664e81', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778485070773-mv8ya08pm', 'admin', '1️⃣ 📊 Progress project saya sendiri', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:50'),
(17, 'f981aa65-f296-4047-afea-538375d595a1', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', '**Lihat Progress Project**\n\nKamu ingin melihat progress project apa? 🤔\n\nSaya akan menampilkan informasi progress project Anda sendiri. Berikut adalah detailnya:\n\n**Project:** SMOKE_AI_PROJECT_1778483884447\n**Status:** In Progress\n**Prioritas:** Normal\n**Task:** 5 task yang sedang Anda kerjakan\n\n**Progress:**\n\n* 2 task selesai (40%)\n* 2 task sedang Anda kerjakan (40%)\n* 1 task belum dimulai (20%)\n\n**Top Task:**\n\n* Task 1: SMOKE_AI_TASK_1778483884447 (40% selesai)\n* Task 2: SMOKE_AI_TASK_1778483936206 (20% selesai)\n\n**Aksi:**\n\nPilih salah satu:\n1️⃣ 📊 Lihat detail task\n2️⃣ 📁 Cari file terkait\n3️⃣ 🔙 Kembali ke menu utama\n\nKetik angka pilihanmu (1, 2, atau 3)', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:37:51'),
(18, '09fcd849-3449-4989-a224-02c080c6ffc7', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'session-1778485490911-8ct31rx2g', 'admin', 'Buat project SMOKE_GPTOSS_RENDER_1778485490376 kategori Lainnya status Planning. Gunakan aksi nyata dan balas dalam markdown yang rapi.', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:44:50'),
(19, 'e37ba2b0-1f62-4771-b265-12c4523f107f', 'c3da1189-4ce3-11f1-be9b-00155da78646', NULL, 'personal-admin-1778467655207-bwr0', 'Berhasil membuat project **SMOKE_GPTOSS_RENDER_1778485490376** dengan kategori **Lainnya** dan status **Planning**. 🎉\n\nApakah ada yang ingin Anda lakukan selanjutnya?\n\nPilih salah satu:\n1️⃣ 📋 Buat task baru  \n2️⃣ 🔍 Lihat detail project  \n3️⃣ 🔙 Kembali ke menu utama  \n\nKetik angka pilihanmu (1, 2, atau 3)\n\n---\n\nProject \"SMOKE_GPTOSS_RENDER_1778485490376\" berhasil dibuat (PRJ-001).', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-11 14:44:51'),
(20, '3e70cdd9-3d76-4725-bf50-d2146c069182', '3cb56c36-4ce3-11f1-be9b-00155da78646', NULL, 'personal-taufik-1778467428475-wvds', 'Halo TAUFIK! 👋 Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 13:03:33'),
(21, 'bae355d3-3bac-4071-b50b-b640cf083d92', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'session-1778565818438-uc2f84co1', 'taufik', 'hai', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 13:03:38'),
(22, 'df34fca9-a306-4a4f-aef1-1070894f613a', '3cb56c36-4ce3-11f1-be9b-00155da78646', NULL, 'personal-taufik-1778467428475-wvds', 'Halo Taufik! 👋  \nAda yang bisa saya bantu hari ini?  \n\nPilih salah satu:\n\n1. Membuat task baru  \n2. Membuat project baru  \n3. Lainnya (tuliskan permintaan spesifik)  \n\nKetik angka pilihanmu (1, 2, atau 3).', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 13:03:40'),
(23, '38e36db0-ea50-41de-9675-53576e780a75', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'session-1778565826753-5h7mixcxz', 'taufik', 'yang lain', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 13:03:46'),
(24, '0a4ec5ef-50bf-4ed3-a91a-9f3194e13ff1', '3cb56c36-4ce3-11f1-be9b-00155da78646', NULL, 'personal-taufik-1778467428475-wvds', 'Halo Taufik! 👋  \nAda banyak hal yang bisa saya bantu selain membuat task atau project. Silakan pilih atau tuliskan permintaan spesifik:\n\n1. Membuat catatan\n2. Mengatur reminder\n3. Membuat laporan\n4. Lainnya (tuliskan permintaan)\n\nKetik angka pilihanmu (1, 2, 3, atau 4) atau tulis permintaan spesifik.', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 13:03:48'),
(25, '4143b3e4-45bc-4a53-8f2b-7b183cf9a989', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'session-1778567721329-ag2k2yk4r', 'taufik', '1', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 13:35:21'),
(26, '1d60f8ff-e538-4a5c-bcd1-b7afb6342328', '3cb56c36-4ce3-11f1-be9b-00155da78646', NULL, 'personal-taufik-1778467428475-wvds', 'Halo Taufik! 👋  \nTentu, saya siap membantu membuat catatan untukmu.  \nBerikut beberapa detail yang biasanya saya butuhkan:\n\n- **Judul catatan**  \n- **Isi catatan** (tulisan lengkap atau poin-poin penting)  \n- **Proyek atau kategori** (opsional, kalau catatan terkait pekerjaan)  \n- **Reminder** (opsional, kalau ingin diingatkan nanti)\n\n**Pilih salah satu:**\n\n1. Saya mau langsung tulis judul dan isi catatan  \n2. Saya mau menambahkan reminder atau kategori  \n3. Saya mau membatalkan\n\nKetik angka pilihanmu (1, 2, atau 3).  \nJika memilih 1, silakan tulis judul dan isi catatan di balasan berikutnya.  \n\nApakah ada hal lain yang ingin kamu tambahkan?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 13:35:22'),
(27, '2fc0ad2e-734e-447a-bc82-08c9eb705659', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'session-1778575665714-8noxrxmqi', 'taufik', 'juduul catatan', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 15:47:45'),
(28, '90094b63-e308-43f1-b724-71301a71793d', '3cb56c36-4ce3-11f1-be9b-00155da78646', NULL, 'personal-taufik-1778467428475-wvds', 'Halo Taufik! 👋  \nSepertinya kamu ingin membuat catatan.  \nBerikut langkahnya:\n\n1. **Tulis judul** – Apa nama atau topik catatanmu?  \n2. **Isi catatan** – Tuliskan poin-poin penting atau teks lengkap.  \n3. **(Opsional)** Tambahkan reminder atau kategori bila perlu.\n\n**Pilih salah satu:**\n\n1. Saya mau langsung tulis judul dan isi catatan  \n2. Saya mau menambahkan reminder atau kategori  \n3. Saya mau membatalkan\n\nKetik angka pilihanmu (1, 2, atau 3).  \n\nJika memilih 1, silakan tulis judul dan isi catatan di balasan berikutnya.  \nTerima kasih!', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-12 15:47:48'),
(39, 'a4213c47-2401-4229-838b-e299e31baef0', '788cce5d-4e72-11f1-a588-00155de01bd2', NULL, 'personal-taufiknrr-1778638898001-os0e', 'Halo taufik! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 09:21:38'),
(40, '352c382a-bcd2-4e79-9162-17790575411e', '339c142c-4e7c-11f1-a588-00155de01bd2', NULL, 'personal-hazevixv-admin-1778643077366-0j78', 'Halo Haze! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 10:31:17'),
(41, 'ba1d0713-7dd6-4339-abb5-addd110cd3e1', '339c142c-4e7c-11f1-a588-00155de01bd2', 'session-1778643081483-q8zv7dqx8', 'hazevixv-admin', 'hai', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 10:31:21'),
(42, '41a9fcec-4c3e-448c-af05-8308442316cf', '339c142c-4e7c-11f1-a588-00155de01bd2', NULL, 'personal-hazevixv-admin-1778643077366-0j78', 'Hai Haze! 😊  \nSenang bisa membantu kamu hari ini. Ada apa yang ingin kamu lakukan?\n\nBerikut beberapa opsi yang bisa saya bantu:\n\n1. Buat task baru  \n2. Update status task  \n3. Lihat progress proyek\n\nKetik angka pilihanmu (1, 2, atau 3) atau beri tahu saya apa yang ingin kamu lakukan!', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 10:31:23'),
(52, '85307bef-d91b-404b-b771-3103a0049f13', 'fd4cf155-4ef2-11f1-b0f8-9254b7f5ac90', NULL, 'personal-vixv-1778694094060-eqzr', 'Halo Taufik! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 17:41:38'),
(53, '4f2bfddb-9d2a-4e04-833b-749e91f8d3f8', 'fd4cf155-4ef2-11f1-b0f8-9254b7f5ac90', 'session-1778694126328-hp10lvmi9', 'vixv', 'hai', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 17:43:16'),
(54, '448e2001-65bc-4b1b-8cbd-31b99035ac57', 'fd4cf155-4ef2-11f1-b0f8-9254b7f5ac90', NULL, 'personal-vixv-1778694094060-eqzr', 'Halo Taufik! 👋  \nAda yang bisa saya bantu hari ini?  \n\n**Pilih salah satu:**\n\n1. Lanjutkan tugas *benerin mobile responsive pwa*  \n2. Mulai tugas *buat multibahasa mbti*  \n3. Lihat status proyek *inyourmbti-website*  \n4. Lainnya (tuliskan detailnya)\n\nKetik angka pilihanmu (1‑4) atau beri keterangan tambahan.', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 17:43:26'),
(55, 'b0211956-78b7-4822-b821-eb94275144b1', 'd7f8354a-4ef6-11f1-b0f8-9254b7f5ac90', NULL, 'personal-haze-1778695749308-316o', 'Halo Siti! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 18:09:14'),
(56, 'ee98987c-dce4-4092-809e-079c3b545497', '0aab427c-4ef7-11f1-b0f8-9254b7f5ac90', 'session-1778694126328-hp10lvmi9', 'vixv', 'haloo sayangkuu cintakuuu', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-13 18:12:27'),
(57, 'ee1747e1-16d7-4834-9150-c79c93f833b3', 'c5b72ff7-4f2e-11f1-b0f8-9254b7f5ac90', NULL, 'personal-vixv-1778719770866-i97z', 'Halo Taufik! Saya adalah asisten AI personal kamu. Saya akan mengingat preferensi dan konteks percakapan kita. Apa yang bisa saya bantu hari ini?', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-14 00:49:35'),
(58, '96e078a7-8de5-4881-a2ad-28819049ccda', '339c142c-4e7c-11f1-a588-00155de01bd2', 'session-1778643081483-q8zv7dqx8', 'hazevixv-admin', 'test', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-05-14 01:28:51'),
(59, '22dbff82-4869-405a-ac7b-71f027662b92', '339c142c-4e7c-11f1-a588-00155de01bd2', NULL, 'personal-hazevixv-admin-1778643077366-0j78', 'Halo Haze! 😊  \nSepertinya kamu hanya mengetik “test”. Ada yang ingin kamu coba atau butuh bantuan dengan task, project, atau laporan?  \n\n**Pilih salah satu:**\n\n1. Buat task baru  \n2. Update status task  \n3. Lihat progress proyek  \n\nKetik angka pilihanmu (1, 2, atau 3) atau beri tahu saya apa yang ingin kamu lakukan!', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-05-14 01:28:58'),
(60, 'de9ccd19-f0f6-4f01-a03c-225392c5483d', '339c142c-4e7c-11f1-a588-00155de01bd2', 'session-1778643081483-q8zv7dqx8', 'hazevixv-admin', 'hai', 'text', NULL, 0, 0, NULL, NULL, NULL, '2026-06-03 02:50:14'),
(61, '8538f82c-1fc5-442e-95ff-b0f4db0fb938', '339c142c-4e7c-11f1-a588-00155de01bd2', NULL, 'personal-hazevixv-admin-1778643077366-0j78', 'Hai Haze! 👋  \nSenang bisa membantu kamu hari ini. Ada yang ingin kamu lakukan?\n\n**Pilih salah satu:**\n\n1. Buat task baru  \n2. Update status task  \n3. Lihat progress proyek  \n\nKetik angka pilihanmu (1, 2, atau 3) atau beri tahu saya apa yang ingin kamu lakukan!', 'ai', NULL, 0, 0, NULL, NULL, NULL, '2026-06-03 02:50:18');
INSERT INTO `chat_sessions` (`session_id`, `conv_id`, `title`, `created_at`, `updated_at`, `last_message_at`, `message_count`, `folder`, `is_archived`, `is_pinned`) VALUES
('session-1778483622591-fy0lm5hfs', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'jawab singkat untuk tes groq', '2026-05-11 14:13:42', '2026-05-11 14:13:42', '2026-05-11 14:13:42', 1, 'general', 0, 0),
('session-1778483856938-xo79tn0wq', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'Buat project SMOKE_AI_ACTION_1778483856491 kategor...', '2026-05-11 14:17:36', '2026-05-11 14:17:36', '2026-05-11 14:17:36', 1, 'general', 0, 0),
('session-1778483884615-c6n5mjy3o', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'Buat task SMOKE_AI_TASK_1778483884447 di project P...', '2026-05-11 14:18:04', '2026-05-11 14:18:04', '2026-05-11 14:18:04', 1, 'general', 0, 0),
('session-1778483936275-q4ykpyp29', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'Buat project SMOKE_AI_CLEAN_1778483936206 kategori...', '2026-05-11 14:18:56', '2026-05-11 14:18:56', '2026-05-11 14:18:56', 1, 'general', 0, 0),
('session-1778485025942-95jkxsuf5', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'New Chat', '2026-05-11 14:37:05', '2026-05-11 14:37:05', '2026-05-11 14:37:05', 1, 'general', 0, 0),
('session-1778485057992-ho18qtnkx', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'New Chat', '2026-05-11 14:37:37', '2026-05-11 14:37:38', '2026-05-11 14:37:38', 1, 'general', 0, 0),
('session-1778485063520-baygqv1f6', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'New Chat', '2026-05-11 14:37:43', '2026-05-11 14:37:43', '2026-05-11 14:37:43', 1, 'general', 0, 0),
('session-1778485070773-mv8ya08pm', 'c3da1189-4ce3-11f1-be9b-00155da78646', '1️⃣ 📊 Progress project saya sendiri', '2026-05-11 14:37:50', '2026-05-11 14:37:50', '2026-05-11 14:37:50', 1, 'general', 0, 0),
('session-1778485490911-8ct31rx2g', 'c3da1189-4ce3-11f1-be9b-00155da78646', 'Buat project SMOKE_GPTOSS_RENDER_1778485490376 kat...', '2026-05-11 14:44:50', '2026-05-11 14:44:50', '2026-05-11 14:44:50', 1, 'general', 0, 0),
('session-1778565818438-uc2f84co1', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'New Chat', '2026-05-12 13:03:38', '2026-05-12 13:03:38', '2026-05-12 13:03:38', 1, 'general', 0, 0),
('session-1778565826753-5h7mixcxz', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'yang lain', '2026-05-12 13:03:46', '2026-05-12 13:03:46', '2026-05-12 13:03:46', 1, 'general', 0, 0),
('session-1778567721329-ag2k2yk4r', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'New Chat', '2026-05-12 13:35:21', '2026-05-12 13:35:21', '2026-05-12 13:35:21', 1, 'general', 0, 0),
('session-1778575665714-8noxrxmqi', '3cb56c36-4ce3-11f1-be9b-00155da78646', 'juduul catatan', '2026-05-12 15:47:45', '2026-05-12 15:47:45', '2026-05-12 15:47:45', 1, 'general', 0, 0),
('session-1778643081483-q8zv7dqx8', '339c142c-4e7c-11f1-a588-00155de01bd2', 'New Chat', '2026-05-13 10:31:21', '2026-06-03 02:50:14', '2026-06-03 02:50:14', 3, 'general', 0, 0),
('session-1778694126328-hp10lvmi9', 'fd4cf155-4ef2-11f1-b0f8-9254b7f5ac90', 'New Chat', '2026-05-13 17:42:06', '2026-05-13 18:12:30', '2026-05-13 18:12:30', 2, 'general', 0, 0),
('session-1778695789188-if8woodiu', 'd7f8354a-4ef6-11f1-b0f8-9254b7f5ac90', 'General Chat', '2026-05-13 18:09:49', '2026-05-13 18:09:49', NULL, 0, 'general', 0, 0),
('session-1778718940947-cd11y5ix7', '018a3649-4ef3-11f1-b0f8-9254b7f5ac90', 'General Chat', '2026-05-14 00:35:41', '2026-05-14 00:35:41', NULL, 0, 'general', 0, 0),
('session-1778719789599-rf9qxs32e', 'c5b72ff7-4f2e-11f1-b0f8-9254b7f5ac90', 'General Chat', '2026-05-14 00:49:50', '2026-05-14 00:49:50', NULL, 0, 'general', 0, 0),
('session-1778722140958-82w7ed4cf', 'ce09215f-4ec5-11f1-a588-00155de01bd2', 'General Chat', '2026-05-14 01:29:01', '2026-05-14 01:29:01', NULL, 0, 'general', 0, 0);

INSERT INTO `notifications` (`id`, `user_id`, `type`, `title`, `body`, `data`, `is_read`, `created_at`, `updated_at`) VALUES
(1, 'admin', 'ai_action', 'AI Administrator\'s AI mengeksekusi aksi', 'Project \"SMOKE_AI_ACTION_1778483856491\" berhasil dibuat (PRJ-001).', '{\"conv_id\": \"c3da1189-4ce3-11f1-be9b-00155da78646\", \"agent_id\": \"personal-admin-1778467655207-bwr0\"}', 1, '2026-05-11 14:17:38', '2026-05-11 14:17:38'),
(4, 'admin', 'ai_action', 'AI Administrator\'s AI mengeksekusi aksi', 'Project \"SMOKE_GPTOSS_RENDER_1778485490376\" berhasil dibuat (PRJ-001).', '{\"conv_id\": \"c3da1189-4ce3-11f1-be9b-00155da78646\", \"agent_id\": \"personal-admin-1778467655207-bwr0\"}', 1, '2026-05-11 14:44:51', '2026-05-11 14:44:51'),
(5, 'admin', 'ai_action', 'New AI Agent dibuat oleh Haazima Taufik', '\"test-ai-agent\" (marketing) telah dibuat dan perlu di-review', '{\"agent_id\": \"agent-1778672450247\", \"created_by\": \"haazima\"}', 0, '2026-05-13 18:40:50', '2026-05-13 18:40:50'),
(6, 'hazevixv-admin', 'ai_action', 'New AI Agent dibuat oleh Haazima Taufik', '\"test-ai-agent\" (marketing) telah dibuat dan perlu di-review', '{\"agent_id\": \"agent-1778672450247\", \"created_by\": \"haazima\"}', 1, '2026-05-13 18:40:50', '2026-05-13 18:40:50'),
(7, 'admin', 'ai_action', 'New AI Agent dibuat oleh Haazima Taufik', '\"test-ai-agent\" (marketing) telah dibuat dan perlu di-review', '{\"agent_id\": \"agent-1778672450266\", \"created_by\": \"haazima\"}', 0, '2026-05-13 18:40:50', '2026-05-13 18:40:50'),
(8, 'hazevixv-admin', 'ai_action', 'New AI Agent dibuat oleh Haazima Taufik', '\"test-ai-agent\" (marketing) telah dibuat dan perlu di-review', '{\"agent_id\": \"agent-1778672450266\", \"created_by\": \"haazima\"}', 1, '2026-05-13 18:40:50', '2026-05-13 18:40:50'),
(9, 'admin', 'ai_action', 'New AI Agent dibuat oleh Haazima Taufik', '\"test-agent\" (marketing) telah dibuat dan perlu di-review', '{\"agent_id\": \"agent-1778674796905\", \"created_by\": \"haazima\"}', 0, '2026-05-13 19:19:56', '2026-05-13 19:19:56'),
(10, 'hazevixv-admin', 'ai_action', 'New AI Agent dibuat oleh Haazima Taufik', '\"test-agent\" (marketing) telah dibuat dan perlu di-review', '{\"agent_id\": \"agent-1778674796905\", \"created_by\": \"haazima\"}', 1, '2026-05-13 19:19:56', '2026-05-13 19:19:56'),
(11, 'haze', 'chat_message', 'hazevixv: Taufik Nur Rahman Ridwan', 'haloo sayangkuu cintakuuu', '{\"msg_id\": \"ee98987c-dce4-4092-809e-079c3b545497\", \"sender\": \"vixv\", \"conv_id\": \"0aab427c-4ef7-11f1-b0f8-9254b7f5ac90\"}', 0, '2026-05-13 18:12:31', '2026-05-13 18:12:31');

INSERT INTO `organizational_units` (`id`, `unit_code`, `workspace_id`, `unit_name`, `unit_type`, `office_type`, `parent_id`, `level`, `path`, `sort_order`, `owner_username`, `direksi_username`, `manager_username`, `description`, `color`, `icon`, `is_active`, `staff_count`, `created_at`, `updated_at`, `created_by`) VALUES
(53, 'WS_006', 'WS-006', 'Haze Vixv Admin', 'company', 'none', NULL, 0, '/WS_006', 0, 'hazevixv-admin', NULL, NULL, 'Workspace root for Haze Vixv Admin', '#7c3aed', 'building', 1, 0, '2026-05-13 10:45:39', '2026-05-13 10:45:39', 'hazevixv-admin'),
(55, 'WS_001', NULL, 'hazevixv', 'company', 'none', NULL, 0, '/WS_001', 0, NULL, NULL, NULL, 'Workspace root for hazevixv', '#7c3aed', 'building', 1, 0, '2026-05-13 15:35:26', '2026-05-13 15:35:26', NULL),
(56, 'WS_007', 'WS-007', 'hazevixv', 'company', 'none', NULL, 0, '/WS_007', 0, 'vixv', NULL, NULL, 'Workspace root for hazevixv', '#7c3aed', 'building', 1, 0, '2026-05-13 17:52:48', '2026-05-13 17:52:48', 'vixv'),
(57, 'WS_009', 'WS-009', 'personal-vixv', 'company', 'none', NULL, 0, '/WS_009', 0, 'vixv', NULL, NULL, 'Workspace root for personal-vixv', '#7c3aed', 'building', 1, 0, '2026-05-14 00:49:55', '2026-05-14 00:49:55', 'vixv');


INSERT INTO `project_workflow_templates` (`template_id`, `category`, `template_name`, `description`, `stages`, `created_at`, `updated_at`) VALUES
('tpl-brand', 'Brand', 'Brand Development Workflow', 'Brand creation and launch process', '[{\"name\": \"Concept Development\", \"division\": \"Marketing\", \"description\": \"Brand concept and strategy\"}, {\"name\": \"Visual Identity\", \"division\": \"Creative\", \"description\": \"Logo, colors, and brand assets\"}, {\"name\": \"Brand Guidelines\", \"division\": \"Creative\", \"description\": \"Create brand style guide\"}, {\"name\": \"Management Review\", \"division\": \"Management\", \"description\": \"Executive approval\"}, {\"name\": \"Launch Campaign\", \"division\": \"Marketing\", \"description\": \"Brand launch and promotion\"}]', '2026-05-10 21:57:26', '2026-05-10 21:57:26'),
('tpl-event', 'Event', 'Event Management Workflow', 'Complete event planning and execution', '[{\"name\": \"Event Planning\", \"division\": \"Event Team\", \"description\": \"Define event scope and objectives\"}, {\"name\": \"Venue & Logistics\", \"division\": \"Operations\", \"description\": \"Book venue and arrange logistics\"}, {\"name\": \"Marketing & Promotion\", \"division\": \"Marketing\", \"description\": \"Promote event and manage registrations\"}, {\"name\": \"Content Preparation\", \"division\": \"Creative\", \"description\": \"Prepare presentations and materials\"}, {\"name\": \"Event Execution\", \"division\": \"Event Team\", \"description\": \"Run the event\"}, {\"name\": \"Post-Event Analysis\", \"division\": \"Event Team\", \"description\": \"Gather feedback and report\"}]', '2026-05-10 21:57:26', '2026-05-10 21:57:26'),
('tpl-factory', 'Factory', 'Factory Operations Workflow', 'Factory production and delivery process', '[{\"name\": \"Order Received\", \"division\": \"Sales\", \"description\": \"Process customer order\"}, {\"name\": \"Material Preparation\", \"division\": \"Warehouse\", \"description\": \"Prepare raw materials\"}, {\"name\": \"Production Planning\", \"division\": \"Production\", \"description\": \"Schedule production\"}, {\"name\": \"Manufacturing\", \"division\": \"Factory\", \"description\": \"Produce items\"}, {\"name\": \"Quality Inspection\", \"division\": \"QC\", \"description\": \"Inspect finished products\"}, {\"name\": \"Packaging & Labeling\", \"division\": \"Warehouse\", \"description\": \"Package for delivery\"}, {\"name\": \"Delivery\", \"division\": \"Logistics\", \"description\": \"Ship to customer\"}]', '2026-05-10 21:57:26', '2026-05-10 21:57:26'),
('tpl-lainnya', 'Lainnya', 'General Project Workflow', 'Generic workflow for other project types', '[{\"name\": \"Planning\", \"division\": \"Project Team\", \"description\": \"Project planning phase\"}, {\"name\": \"Execution\", \"division\": \"Project Team\", \"description\": \"Execute project\"}, {\"name\": \"Review\", \"division\": \"Management\", \"description\": \"Review and approve\"}, {\"name\": \"Completion\", \"division\": \"Project Team\", \"description\": \"Finalize and close\"}]', '2026-05-10 21:57:26', '2026-05-10 21:57:26'),
('tpl-manufacture', 'Manufacture', 'Manufacturing Workflow', 'Complete manufacturing process from planning to distribution', '[{\"name\": \"Planning & Design\", \"division\": \"Marketing\", \"description\": \"Product planning and initial design\"}, {\"name\": \"Creative Design\", \"division\": \"Creative\", \"description\": \"Detailed design and mockups\"}, {\"name\": \"Material Sourcing\", \"division\": \"Procurement\", \"description\": \"Source and order materials\"}, {\"name\": \"Production\", \"division\": \"Factory\", \"description\": \"Manufacturing process\"}, {\"name\": \"Quality Control\", \"division\": \"QC\", \"description\": \"Quality inspection and testing\"}, {\"name\": \"Packaging\", \"division\": \"Factory\", \"description\": \"Product packaging\"}, {\"name\": \"Distribution\", \"division\": \"Logistics\", \"description\": \"Shipping and delivery\"}]', '2026-05-10 21:57:26', '2026-05-10 21:57:26'),
('tpl-office', 'Office', 'Office Project Workflow', 'Standard office project management', '[{\"name\": \"Initiation\", \"division\": \"Management\", \"description\": \"Project approval and kickoff\"}, {\"name\": \"Planning\", \"division\": \"Project Team\", \"description\": \"Detailed project planning\"}, {\"name\": \"Execution\", \"division\": \"Project Team\", \"description\": \"Execute project tasks\"}, {\"name\": \"Monitoring\", \"division\": \"Project Team\", \"description\": \"Track progress and adjust\"}, {\"name\": \"Review & Closure\", \"division\": \"Management\", \"description\": \"Final review and documentation\"}]', '2026-05-10 21:57:26', '2026-05-10 21:57:26');
INSERT INTO `projects` (`id`, `project_id`, `project_name`, `category`, `owner`, `assignees`, `status`, `notes`, `url`, `brief`, `progress`, `due_date`, `start_date`, `closed_date`, `version`, `created_at`, `updated_at`, `created_by`, `visibility`, `workspace_id`) VALUES
(8, 'PRJ-003', 'inyourmbti-website', 'Client Project', 'vixv', 'vixv', 'Active', 'Website ini bertujuan menyediakan informasi dan alat interaktif mengenai MBTI bagi pengguna. Proyek melibatkan pembuatan front-end responsif dan integrasi API penilaian.', 'https://www.inyourmbti.com\nhttps://github.com/inyourmbti/website', 'Membangun situs web \'InYourMBTI\' yang menawarkan tes MBTI, profil tipe, dan rekomendasi karir. Tujuan: meningkatkan keterlibatan pengguna, menyediakan data analitik, dan memfasilitasi komunitas. Hasil: platform yang mudah digunakan, responsif, dan terintegrasi dengan database pengguna.', '12.50', '2026-05-19', '2026-05-15 00:00:00', NULL, 2, '2026-05-13 17:15:12', '2026-05-13 17:27:52', 109, 'public', 'WS-007'),
(9, 'PRJ-004', 'inyourtask-website (bikin web task management + ai assistant & custom ai)', 'Client Project', 'vixv', 'vixv, haze', 'Active', 'Proyek ini bertujuan membuat platform manajemen tugas berbasis web yang terintegrasi dengan asisten AI. Fokus pada kemudahan penggunaan dan otomatisasi proses kerja. Menggabungkan teknologi AI kustom untuk meningkatkan produktivitas pengguna.', 'https://github.com/inyourtask/website\nhttps://inyourtask.com', 'Inyourtask-website akan menyediakan antarmuka intuitif untuk membuat, mengelola, dan melacak tugas, serta fitur kolaborasi tim. Asisten AI akan membantu pengguna dengan rekomendasi prioritas, pengingat otomatis, dan analisis data tugas. Hasil akhir berupa aplikasi web responsif, API backend yang skalabel, serta modul AI yang dapat disesuaikan, meningkatkan efisiensi kerja dan memudahkan integrasi dengan sistem lain.', '25.00', '2026-05-22', '2026-05-18 00:00:00', NULL, 1, '2026-05-13 18:20:49', '2026-05-14 00:57:27', 109, 'public', 'WS-007'),
(10, 'PRJ-005', 'haze-website-brainstorm (riset bikin website yang sangat profitable)', 'Marketing', 'vixv', 'vixv', 'Active', 'Proyek ini bertujuan untuk melakukan riset dan brainstorming ide website yang dapat menghasilkan pendapatan tinggi. Fokus pada analisis pasar, tren digital, dan model bisnis yang menguntungkan.', 'https://www.oberlo.com/blog/website-ideas\nhttps://www.businessnewsdaily.com/15723-website-ideas.html', 'Tujuan utama proyek ini adalah mengidentifikasi niche pasar yang belum dimanfaatkan, merancang konsep website yang menarik bagi audiens target, dan menentukan strategi monetisasi yang optimal. Hasilnya akan berupa daftar ide website potensial lengkap dengan analisis SWOT, estimasi pendapatan, dan roadmap implementasi. Proyek ini akan memanfaatkan data pasar, studi kompetitor, dan teknik brainstorming kreatif untuk menghasilkan solusi yang scalable dan profitabel.', '50.00', '2026-05-14', '2026-05-14 00:00:00', NULL, 1, '2026-05-13 18:22:04', '2026-05-14 00:41:49', 109, 'public', 'WS-007');
INSERT INTO `sessions` (`id`, `user_id`, `session_token`, `expires_at`, `created_at`) VALUES
(13, 108, 'fd7f7957016d3f1f3876939689708b81e057fef82856db8f5ee787702e28b809', '2026-05-20 10:18:38', '2026-05-13 10:18:37'),
(14, 108, 'c59bf30fbe5952d5fa6773274bf056dadf5f1613a0c038b8617736aa48f6857c', '2026-05-20 10:46:27', '2026-05-13 10:46:27'),
(15, 108, '90aca9ef0f8244ea642843e0b63d80582bb540daa87662b9c41dbf6b7c39d3c6', '2026-05-20 10:46:33', '2026-05-13 10:46:33'),
(16, 108, '98c1455715b07eb7ae1f436a54b1953c009e5b3d1233f507d68cf4e89ef83866', '2026-05-20 10:46:36', '2026-05-13 10:46:36'),
(17, 108, 'fc0d603742bd2b33d406a597b95e6b71755c38026d99d6a30b82352dcb656b94', '2026-05-20 10:46:40', '2026-05-13 10:46:40'),
(18, 108, '64c19619006fad4338ed517f0e24512143127536f2befaf96bc80be947b887bc', '2026-05-20 10:48:46', '2026-05-13 10:48:46'),
(19, 108, 'cf64aa74a4372cd0eabdc7b44d7466d10c303d10158f38ff5e519fd4baa0a1c5', '2026-05-20 10:48:53', '2026-05-13 10:48:52'),
(25, 108, '56f4c06fb7fe961096fdcd1ec0c1b14aa969d5c7eb659edd460baf9346771209', '2026-05-21 00:44:19', '2026-05-13 17:44:23'),
(29, 109, '407a2f0447d516563e49018d33443da118a5024733eb87fb37246355ef0dbff0', '2026-05-21 00:02:55', '2026-05-14 00:02:55'),
(31, 109, '314179d1b714ef8c5bb185efa08ccad59bb32a32f1f8d5aa6481c587b26d956e', '2026-05-21 01:34:12', '2026-05-14 01:34:12'),
(32, 109, '3dc237d7154a09d9cc60c5c4034a061374f17de5fb93dd4c36b0d5026492869c', '2026-05-21 01:35:22', '2026-05-14 01:35:22');
INSERT INTO `subscription_plans` (`id`, `name`, `description`, `price`, `duration_days`, `max_personal_ai`, `max_worker_ai`, `features`, `is_active`, `created_at`) VALUES
(1, 'Free', 'Free tier with limited personal AI. Max 3 Personal AI with llama-3.1-8b-instant model.', '0.00', 9999, 3, 0, '{\"max_personal_ai\": 3, \"personal_ai_model\": \"llama-3.1-8b-instant\", \"can_create_personal_ai\": true}', 1, '2026-05-13 12:37:16'),
(2, 'Basic', 'Basic plan with more personal AI and Worker AI access.', '50000.00', 30, 10, 5, '{\"max_worker_ai\": 5, \"max_personal_ai\": 10, \"personal_ai_model\": \"any\", \"can_create_personal_ai\": true}', 1, '2026-05-13 12:37:16'),
(3, 'Pro', 'Professional plan with unlimited AI access.', '150000.00', 30, -1, -1, '{\"max_worker_ai\": -1, \"max_personal_ai\": -1, \"personal_ai_model\": \"any\", \"can_create_personal_ai\": true}', 1, '2026-05-13 12:37:16');
INSERT INTO `tasks` (`id`, `task_id`, `task_name`, `project_id`, `assignee`, `assignees`, `status`, `priority`, `progress`, `due_date`, `notes`, `url`, `brief`, `start_date`, `log_notes`, `version`, `created_at`, `updated_at`, `created_by`, `visibility`, `workspace_id`) VALUES
(4, 'TSK-002', 'benerin mobile responsive pwa (terutama page chat) dll', 'PRJ-003', NULL, 'vixv', 'In Progress', 'High', '25%', '2026-05-15', 'Proyek PWA mengalami masalah responsivitas di perangkat mobile, khususnya pada halaman chat.', 'https://developers.google.com/web/progressive-web-apps\nhttps://developer.mozilla.org/en-US/docs/Web/CSS/Media_Queries', 'Tujuan proyek adalah memperbaiki responsivitas mobile pada PWA, dengan fokus utama pada halaman chat. Persyaratan meliputi desain responsif, elemen touch-friendly, dan performa optimal di semua ukuran layar. Hasil yang diharapkan adalah tampilan yang konsisten, navigasi lancar, dan pengalaman pengguna yang baik pada perangkat mobile.', '2026-05-13 17:17:02', NULL, 1, '2026-05-13 17:17:02', '2026-05-13 17:17:02', 109, 'public', 'WS-007'),
(6, 'TSK-004', 'buat multibahasa mbti (inggris , korea, dll)', 'PRJ-003', NULL, 'vixv', 'To Do', 'Normal', '0%', '2026-05-19', 'Proyek ini bertujuan membuat sistem MBTI yang mendukung berbagai bahasa, termasuk Inggris, Korea, dan bahasa lainnya. Fokus utama adalah menyediakan terminologi dan deskripsi tipe kepribadian yang akurat serta terjemahan yang konsisten.', 'https://en.wikipedia.org/wiki/Myers%E2%80%93Briggs_Type_Indicator\nhttps://ko.wikipedia.org/wiki/마이어스-브릭스_성격유형지표', 'Tujuan: Mengembangkan modul multibahasa untuk MBTI yang memungkinkan pengguna memilih bahasa (Inggris, Korea, dll.) dan melihat deskripsi tipe kepribadian secara akurat. Persyaratan: Basis data tipe MBTI, terjemahan terverifikasi, UI yang responsif, dan API untuk integrasi. Outcome: Sistem siap pakai dengan dukungan minimal tiga bahasa, dokumentasi, dan contoh penggunaan.', NULL, NULL, 2, '2026-05-13 17:19:03', '2026-05-14 00:08:17', 109, 'public', 'WS-007'),
(7, 'TSK-005', 'optimasi mobile inyourtask', 'PRJ-004', NULL, 'vixv', 'In Progress', 'Normal', '25%', '2026-05-18', 'Optimasi mobile diperlukan untuk meningkatkan performa aplikasi web pada perangkat seluler. Pengguna sering mengalami waktu loading lama yang memengaruhi kepuasan dan konversi.', 'https://developer.mozilla.org/en-US/docs/Web/Performance\nhttps://developers.google.com/speed/pagespeed/insights/', 'Tujuan: meningkatkan kecepatan dan responsivitas aplikasi mobile. Persyaratan: kompresi gambar, lazy loading, minifikasi CSS/JS, penggunaan cache, dan pengoptimalan rendering. Outcome: waktu loading <2 detik, skor PageSpeed >90, dan peningkatan retensi pengguna.', '2026-05-14 00:07:48', NULL, 3, '2026-05-14 00:07:48', '2026-05-14 00:42:32', 109, 'public', 'WS-007'),
(8, 'TSK-006', 'memitigasi roadmap build website', 'PRJ-005', NULL, 'vixv', 'In Progress', 'Normal', '50%', '2026-05-14', 'Tim pengembangan website sedang meninjau roadmap untuk mengidentifikasi potensi risiko dan mengimplementasikan mitigasi. Fokus utama adalah memastikan deliverables tepat waktu dan sesuai standar kualitas. Langkah ini penting untuk menghindari keterlambatan dan biaya tambahan.', 'https://www.smashingmagazine.com/2023/06/website-development-roadmap/\nhttps://www.atlassian.com/software/jira/guides/roadmap', 'Tujuan: Mengurangi risiko dalam pembuatan website dengan memperbarui roadmap dan menyiapkan rencana mitigasi. Persyaratan: Analisis risiko, penetapan prioritas, alokasi sumber daya, dan komunikasi dengan stakeholder. Hasil: Roadmap terupdate, rencana mitigasi yang jelas, dan timeline yang realistis untuk setiap fase pengembangan.', '2026-05-14 00:10:01', NULL, 2, '2026-05-14 00:10:01', '2026-05-14 00:41:47', 109, 'public', 'WS-007'),
(9, 'TSK-007', 'cari metode biar lebih ringan loading dan setiap page nya', 'PRJ-004', NULL, 'vixv', 'Minggu Ini', 'High', '0%', '2026-05-22', 'Pengguna ingin meningkatkan performa website dengan mengurangi waktu loading tiap halaman. Fokus pada optimasi front-end dan server-side rendering.', 'https://web.dev/performance/\\nhttps://developer.mozilla.org/en-US/docs/Web/Performance', 'Tujuan: Mengurangi waktu loading halaman menjadi <2 detik dan meningkatkan pengalaman pengguna. Persyaratan: Analisis bottleneck, implementasi lazy loading, kompresi gambar, penggunaan CDN, minifikasi CSS/JS, dan server-side rendering. Outcome: Halaman lebih responsif, bounce rate turun, dan SEO score meningkat.', '2026-05-14 00:57:26', NULL, 1, '2026-05-14 00:57:26', '2026-05-14 00:57:26', 109, 'public', 'WS-007');

INSERT INTO `user_agent_assignments` (`id`, `agent_id`, `username`, `access_type`, `activation_code`, `is_approved`, `assigned_by`, `assigned_at`, `activated_at`, `is_active`) VALUES
(6, 'ws-WS-006-sa-worker-1778661227581-qqyw', 'hazevixv-admin', 'free', NULL, 1, 'hazevixv-admin', '2026-05-13 18:14:05', NULL, 1);


INSERT INTO `users` (`id`, `username`, `password`, `full_name`, `email`, `avatar`, `bio`, `phone`, `role`, `job_position`, `organization`, `is_active`, `created_at`, `updated_at`, `last_login`) VALUES
(108, 'hazevixv-admin', '$2b$10$ZwEwkdRgUPHqk0t6kdjJsuESz7H0RK/LidKlYIU9WwitV4pzqxUzC', 'Haze Vixv Admin', 'admin@hazevixv.com', 'avatar/user-hazevixv-admin-1780455092128.jpg', NULL, NULL, 'admin', NULL, NULL, 1, '2026-05-13 10:09:51', '2026-06-03 02:51:32', NULL),
(109, 'vixv', '$2b$10$UAgFL3IObL/R1iw/nQUa2u3nxKih86GI1yCeZWJ8HPjhgNBBMvsJO', 'Taufik Nur Rahman Ridwan', 'taufiknrr.work@gmail.com', NULL, NULL, '+6285947076106', 'user', NULL, 'vixv corp', 1, '2026-05-13 16:53:57', '2026-05-14 00:47:28', NULL),
(111, 'haze', '$2b$10$lte9cj9DeBH9Lcc8SIk3geCGcVhA2zob6eeFkVJG3wCRNmS6BJ1qG', 'Siti Haazima Al-Maas Suryani', 'hazevixv@gmail.com', NULL, NULL, NULL, 'user', NULL, NULL, 1, '2026-05-13 18:03:58', '2026-05-13 18:03:58', NULL);
INSERT INTO `weekly_snapshot` (`id`, `timestamp`, `item_type`, `item_id`, `item_name`, `project_name`, `change_type`, `from_version`, `to_version`, `from_value`, `to_value`, `changed_by`, `notes`) VALUES
(1, '2026-05-11 14:16:36', 'Project', 'PRJ-001', 'SMOKE_GROQ_1778483796525', NULL, 'Created', NULL, 1, NULL, 'Lainnya • Planning', 'Administrator', 'Project created'),
(2, '2026-05-11 14:16:37', 'Project', 'PRJ-001', 'SMOKE_GROQ_1778483796525', NULL, 'Status', 1, 2, 'Planning', 'Active', 'Administrator', 'Auto-increment'),
(3, '2026-05-11 14:16:37', 'Task', 'TSK-001', 'SMOKE_TASK_1778483796525', 'PRJ-001', 'Created', NULL, 1, NULL, 'Backlog • Normal • 0%', 'Administrator', 'Task created'),
(4, '2026-05-11 14:16:38', 'Task', 'TSK-001', 'SMOKE_TASK_1778483796525', 'PRJ-001', 'Status', 1, 2, 'Backlog', 'In Progress', 'Administrator', 'Auto-increment'),
(5, '2026-05-11 14:16:38', 'Task', 'TSK-001', 'SMOKE_TASK_1778483796525', 'PRJ-001', 'Progress', 1, 2, '0%', '25%', 'Administrator', 'Auto-increment'),
(6, '2026-05-11 14:16:38', 'Task', 'TSK-001', 'SMOKE_TASK_1778483796525', 'PRJ-001', 'Deleted', 2, 2, 'In Progress', NULL, 'Administrator', 'Task deleted'),
(7, '2026-05-11 14:16:38', 'Project', 'PRJ-001', 'SMOKE_GROQ_1778483796525', NULL, 'Deleted', 2, 2, 'Active', NULL, 'Administrator', 'Project deleted'),
(8, '2026-05-11 14:17:38', 'Project', 'PRJ-001', 'SMOKE_AI_ACTION_1778483856491', NULL, 'Created', NULL, 1, NULL, 'Lainnya • Planning', 'Administrator', 'Project created'),
(9, '2026-05-11 14:17:38', 'Project', 'PRJ-001', 'SMOKE_AI_ACTION_1778483856491', NULL, 'Deleted', 1, 1, 'Planning', NULL, 'Administrator', 'Project deleted'),
(10, '2026-05-11 14:18:04', 'Project', 'PRJ-001', 'SMOKE_AI_TASK_PROJECT_1778483884447', NULL, 'Created', NULL, 1, NULL, 'Lainnya • Planning', 'Administrator', 'Project created'),
(11, '2026-05-11 14:18:05', 'Task', 'TSK-001', 'SMOKE_AI_TASK_1778483884447', 'PRJ-001', 'Created', NULL, 1, NULL, 'Backlog • Normal • 0%', 'Administrator', 'Task created'),
(12, '2026-05-11 14:18:05', 'Task', 'TSK-001', 'SMOKE_AI_TASK_1778483884447', 'PRJ-001', 'Deleted', 1, 1, 'Backlog', NULL, 'Administrator', 'Task deleted'),
(13, '2026-05-11 14:18:05', 'Project', 'PRJ-001', 'SMOKE_AI_TASK_PROJECT_1778483884447', NULL, 'Deleted', 1, 1, 'Planning', NULL, 'Administrator', 'Project deleted'),
(14, '2026-05-11 14:18:57', 'Project', 'PRJ-001', 'SMOKE_AI_CLEAN_1778483936206', NULL, 'Created', NULL, 1, NULL, 'Lainnya • Planning', 'Administrator', 'Project created'),
(15, '2026-05-11 14:18:57', 'Project', 'PRJ-001', 'SMOKE_AI_CLEAN_1778483936206', NULL, 'Deleted', 1, 1, 'Planning', NULL, 'Administrator', 'Project deleted'),
(16, '2026-05-11 14:44:51', 'Project', 'PRJ-001', 'SMOKE_GPTOSS_RENDER_1778485490376', NULL, 'Created', NULL, 1, NULL, 'Lainnya • Planning', 'Administrator', 'Project created'),
(17, '2026-05-11 14:44:52', 'Project', 'PRJ-001', 'SMOKE_GPTOSS_RENDER_1778485490376', NULL, 'Deleted', 1, 1, 'Planning', NULL, 'Administrator', 'Project deleted'),
(18, '2026-05-13 08:31:38', 'Project', 'PRJ-001', 'mbti-website-haze', NULL, 'Created', NULL, 1, NULL, 'Development • Active', 'Haazima Taufik', 'Project created'),
(19, '2026-05-13 19:11:17', 'Task', 'TSK-001', 'testing', NULL, 'Created', NULL, 1, NULL, 'Normal • To Do', 'Haazima Taufik', 'Task created'),
(20, '2026-05-13 19:14:37', 'Project', 'PRJ-002', 'testing 2', NULL, 'Created', NULL, 1, NULL, 'Development • Active', 'Haazima Taufik', 'Project created'),
(21, '2026-05-13 19:40:06', 'Task', 'TSK-001', 'testing', 'PRJ-001', 'Assignees', 1, 2, NULL, NULL, 'Haazima Taufik', 'Auto-increment'),
(22, '2026-05-13 19:40:06', 'Task', 'TSK-001', 'testing', 'PRJ-001', 'Status', 1, 2, 'To Do', 'In Progress', 'Haazima Taufik', 'Auto-increment'),
(23, '2026-05-13 19:40:19', 'Task', 'TSK-001', 'testing', 'PRJ-001', 'Assignees', 2, 3, NULL, NULL, 'Haazima Taufik', 'Auto-increment'),
(24, '2026-05-13 19:40:19', 'Task', 'TSK-001', 'testing', 'PRJ-001', 'Progress', 2, 3, '0%', '25%', 'Haazima Taufik', 'Auto-increment'),
(25, '2026-05-13 17:15:12', 'Project', 'PRJ-003', 'inyourmbti-website', NULL, 'Created', NULL, 1, NULL, 'Development|Design • Active', 'Taufik Nur Rahman Ridwan', 'Project created'),
(26, '2026-05-13 17:15:42', 'Project', 'PRJ-003', 'inyourmbti-website', NULL, 'Category', 1, 2, 'Development|Design', 'Client Project', 'Taufik Nur Rahman Ridwan', 'Auto-increment'),
(27, '2026-05-13 17:17:03', 'Task', 'TSK-002', 'benerin mobile responsive pwa (terutama page chat) dll', NULL, 'Created', NULL, 1, NULL, 'High • In Progress', 'Taufik Nur Rahman Ridwan', 'Task created'),
(28, '2026-05-13 17:18:57', 'Task', 'TSK-003', 'buat multibahasa mbti (inggris , korea, dll)', NULL, 'Created', NULL, 1, NULL, 'Normal • Backlog', 'Taufik Nur Rahman Ridwan', 'Task created'),
(29, '2026-05-13 17:19:03', 'Task', 'TSK-004', 'buat multibahasa mbti (inggris , korea, dll)', NULL, 'Created', NULL, 1, NULL, 'Normal • Backlog', 'Taufik Nur Rahman Ridwan', 'Task created'),
(30, '2026-05-13 17:27:53', 'Task', 'TSK-003', 'buat multibahasa mbti (inggris , korea, dll)', 'PRJ-003', 'Deleted', 1, 1, 'Backlog', NULL, 'Taufik Nur Rahman Ridwan', 'Task deleted'),
(31, '2026-05-13 18:20:49', 'Project', 'PRJ-004', 'inyourtask-website (bikin web task management + ai assistant & custom ai)', NULL, 'Created', NULL, 1, NULL, 'Client Project • Active', 'Taufik Nur Rahman Ridwan', 'Project created'),
(32, '2026-05-13 18:22:05', 'Project', 'PRJ-005', 'haze-website-brainstorm (riset bikin website yang sangat profitable)', NULL, 'Created', NULL, 1, NULL, 'Marketing • Active', 'Taufik Nur Rahman Ridwan', 'Project created'),
(33, '2026-05-13 18:22:05', 'Project', 'PRJ-006', 'haze-website-brainstorm (riset bikin website yang sangat profitable)', NULL, 'Created', NULL, 1, NULL, 'Marketing • Active', 'Taufik Nur Rahman Ridwan', 'Project created'),
(34, '2026-05-13 18:23:42', 'Project', 'PRJ-006', 'haze-website-brainstorm (riset bikin website yang sangat profitable)', NULL, 'Deleted', 1, 1, 'Active', NULL, 'Taufik Nur Rahman Ridwan', 'Project deleted'),
(35, '2026-05-14 00:07:49', 'Task', 'TSK-005', 'optimasi mobile inyourtask', NULL, 'Created', NULL, 1, NULL, 'Normal • In Progress', 'Taufik Nur Rahman Ridwan', 'Task created'),
(36, '2026-05-14 00:08:17', 'Task', 'TSK-004', 'buat multibahasa mbti (inggris , korea, dll)', 'PRJ-003', 'Status', 1, 2, 'Backlog', 'To Do', 'Taufik Nur Rahman Ridwan', 'Auto-increment'),
(37, '2026-05-14 00:08:17', 'Task', 'TSK-004', 'buat multibahasa mbti (inggris , korea, dll)', 'PRJ-003', 'Due Date', 1, 2, 'Tue May 19', '2026-05-19', 'Taufik Nur Rahman Ridwan', 'Auto-increment'),
(38, '2026-05-14 00:10:01', 'Task', 'TSK-006', 'memitigasi roadmap build website', NULL, 'Created', NULL, 1, NULL, 'Normal • In Progress', 'Taufik Nur Rahman Ridwan', 'Task created'),
(39, '2026-05-14 00:41:47', 'Task', 'TSK-006', 'memitigasi roadmap build website', 'PRJ-005', 'Due Date', 1, 2, 'Tue May 19', '2026-05-14', 'Taufik Nur Rahman Ridwan', 'Auto-increment'),
(40, '2026-05-14 00:42:01', 'Task', 'TSK-005', 'optimasi mobile inyourtask', 'PRJ-004', 'Due Date', 1, 2, 'Mon May 18', '2026-05-20', 'Taufik Nur Rahman Ridwan', 'Auto-increment'),
(41, '2026-05-14 00:42:31', 'Task', 'TSK-005', 'optimasi mobile inyourtask', 'PRJ-004', 'Due Date', 2, 3, 'Wed May 20', '2026-05-18', 'Taufik Nur Rahman Ridwan', 'Auto-increment'),
(42, '2026-05-14 00:57:26', 'Task', 'TSK-007', 'cari metode biar lebih ringan loading dan setiap page nya', NULL, 'Created', NULL, 1, NULL, 'High • Minggu Ini', 'Taufik Nur Rahman Ridwan', 'Task created');
INSERT INTO `workspace_invites` (`id`, `invite_code`, `workspace_id`, `email`, `role`, `invited_by`, `expires_at`, `accepted_by`, `accepted_at`, `is_active`, `created_at`, `updated_at`) VALUES
(3, 'INV-9B62582598', 'WS-007', 'hazevixv@gmail.com', 'admin', 'vixv', '2026-05-20 17:49:02', NULL, NULL, 1, '2026-05-13 17:49:02', '2026-05-13 17:49:02'),
(4, 'INV-66ED160F9F', 'WS-007', 'hazevixv@gmail.com', 'admin', 'vixv', '2026-05-20 17:55:02', 'haazima', '2026-05-13 17:55:49', 0, '2026-05-13 17:55:03', '2026-05-13 17:55:49'),
(5, 'INV-E3C70E2E9B', 'WS-007', NULL, 'member', 'vixv', '2026-05-20 18:02:23', NULL, NULL, 1, '2026-05-13 18:02:24', '2026-05-13 18:02:24'),
(6, 'INV-02E79FB4AE', 'WS-007', NULL, 'admin', 'vixv', '2026-05-20 18:05:24', NULL, NULL, 1, '2026-05-13 18:05:24', '2026-05-13 18:05:24'),
(7, 'INV-22E137637C', 'WS-007', 'hazevixv@gmail.com', 'admin', 'vixv', '2026-05-20 18:05:34', 'haze', '2026-05-13 18:05:49', 0, '2026-05-13 18:05:34', '2026-05-13 18:05:49');
INSERT INTO `workspace_members` (`id`, `workspace_id`, `username`, `role`, `is_primary`, `joined_at`, `joined_by`) VALUES
(6, 'WS-006', 'hazevixv-admin', 'owner', 1, '2026-05-13 10:12:36', 'hazevixv-admin'),
(7, 'WS-007', 'vixv', 'owner', 0, '2026-05-13 16:54:00', 'vixv'),
(9, 'WS-008', 'haze', 'owner', 0, '2026-05-13 18:04:00', 'haze'),
(10, 'WS-007', 'haze', 'admin', 1, '2026-05-13 18:05:49', 'haze'),
(11, 'WS-009', 'vixv', 'owner', 1, '2026-05-14 00:45:17', 'vixv');
INSERT INTO `workspace_roles` (`id`, `role_name`, `role_label`, `role_order`, `is_active`, `created_at`) VALUES
(1, 'owner', 'Owner', 1, 1, '2026-05-12 12:22:57'),
(2, 'admin', 'Admin', 2, 1, '2026-05-12 12:22:57'),
(3, 'manager', 'Manager', 3, 1, '2026-05-12 12:22:57'),
(4, 'member', 'Member', 4, 1, '2026-05-12 12:22:57'),
(5, 'guest', 'Guest', 5, 1, '2026-05-12 12:22:57');
INSERT INTO `workspaces` (`id`, `workspace_id`, `slug`, `name`, `description`, `type`, `owner_username`, `created_by`, `is_active`, `created_at`, `updated_at`) VALUES
(3, 'WS-003', 'taufik-nur-rahman-ridwan', 'TAUFIK NUR RAHMAN RIDWAN', NULL, 'personal', 'taufik', 'taufik', 1, '2026-05-12 13:03:04', '2026-05-12 13:03:04'),
(4, 'WS-004', 'administrator-s-workspace', 'Administrator\'s Workspace', 'Personal workspace for admin', 'personal', 'admin', 'admin', 1, '2026-05-12 15:30:50', '2026-05-12 15:30:50'),
(5, 'WS-005', 'taufik-nur-rahman-ridwan-2', 'taufik nur rahman ridwan', NULL, 'personal', 'taufiknrr', 'taufiknrr', 1, '2026-05-13 09:08:03', '2026-05-13 09:08:03'),
(6, 'WS-006', 'haze-vixv-admin', 'Haze Vixv Admin', NULL, 'personal', 'hazevixv-admin', 'hazevixv-admin', 1, '2026-05-13 10:12:36', '2026-05-13 10:12:36'),
(7, 'WS-007', 'hazevixv-2', 'hazevixv', NULL, 'team', 'vixv', 'vixv', 1, '2026-05-13 16:53:59', '2026-05-13 16:53:59'),
(8, 'WS-008', 'personal-haze', 'personal-haze', NULL, 'team', 'haze', 'haze', 1, '2026-05-13 18:03:59', '2026-05-13 18:03:59'),
(9, 'WS-009', 'personal-vixv', 'personal-vixv', NULL, 'team', 'vixv', 'vixv', 1, '2026-05-14 00:45:16', '2026-05-14 00:46:18');


/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;