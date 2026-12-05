-- Portfolio schema. Flyway connects as the database owner (flyway).
-- portfolio_app is created by CloudNativePG before this runs in-cluster.
-- The block below creates it on a vanilla Postgres (CI) when the role is absent.

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'portfolio_app') THEN
    CREATE ROLE portfolio_app LOGIN;
  END IF;
END
$$;

CREATE TABLE person (
  id SMALLINT PRIMARY KEY CHECK (id = 1),
  first_name TEXT NOT NULL,
  last_name TEXT NOT NULL,
  display_name TEXT NOT NULL,
  role TEXT NOT NULL,
  avatar TEXT NOT NULL,
  email TEXT NOT NULL,
  phone TEXT NOT NULL,
  location TEXT NOT NULL,
  languages TEXT[] NOT NULL DEFAULT '{}'
);

CREATE TABLE social_link (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  person_id SMALLINT NOT NULL REFERENCES person (id),
  sort_order SMALLINT NOT NULL,
  name TEXT NOT NULL,
  icon TEXT NOT NULL,
  link TEXT NOT NULL,
  essential BOOLEAN NOT NULL DEFAULT false
);

CREATE INDEX social_link_person_id_idx ON social_link (person_id);

CREATE TABLE newsletter (
  id SMALLINT PRIMARY KEY CHECK (id = 1),
  display BOOLEAN NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL
);

CREATE TABLE home_page (
  id SMALLINT PRIMARY KEY CHECK (id = 1),
  path TEXT NOT NULL,
  image TEXT NOT NULL,
  label TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  headline TEXT NOT NULL,
  featured_display BOOLEAN NOT NULL,
  featured_title TEXT NOT NULL DEFAULT '',
  featured_href TEXT NOT NULL,
  subline TEXT NOT NULL
);

CREATE TABLE about_page (
  id SMALLINT PRIMARY KEY CHECK (id = 1),
  path TEXT NOT NULL,
  label TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  toc_display BOOLEAN NOT NULL,
  toc_sub_items BOOLEAN NOT NULL,
  avatar_display BOOLEAN NOT NULL,
  calendar_display BOOLEAN NOT NULL,
  calendar_link TEXT NOT NULL,
  intro_display BOOLEAN NOT NULL,
  intro_title TEXT NOT NULL,
  intro_description TEXT NOT NULL,
  work_display BOOLEAN NOT NULL,
  work_title TEXT NOT NULL,
  studies_display BOOLEAN NOT NULL,
  studies_title TEXT NOT NULL,
  technical_display BOOLEAN NOT NULL,
  technical_title TEXT NOT NULL
);

CREATE TABLE experience (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  sort_order SMALLINT NOT NULL,
  company TEXT NOT NULL DEFAULT '',
  timeframe TEXT NOT NULL,
  role TEXT NOT NULL
);

CREATE TABLE experience_achievement (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  experience_id SMALLINT NOT NULL REFERENCES experience (id),
  sort_order SMALLINT NOT NULL,
  body TEXT NOT NULL
);

CREATE INDEX experience_achievement_experience_id_idx ON experience_achievement (experience_id);

CREATE TABLE experience_image (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  experience_id SMALLINT NOT NULL REFERENCES experience (id),
  sort_order SMALLINT NOT NULL,
  src TEXT NOT NULL,
  alt TEXT NOT NULL,
  width INTEGER NOT NULL,
  height INTEGER NOT NULL
);

CREATE INDEX experience_image_experience_id_idx ON experience_image (experience_id);

CREATE TABLE institution (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  sort_order SMALLINT NOT NULL,
  name TEXT NOT NULL,
  description TEXT NOT NULL
);

CREATE TABLE skill (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  sort_order SMALLINT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL
);

CREATE TABLE skill_tag (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  skill_id SMALLINT NOT NULL REFERENCES skill (id),
  sort_order SMALLINT NOT NULL,
  name TEXT NOT NULL,
  icon TEXT NOT NULL
);

CREATE INDEX skill_tag_skill_id_idx ON skill_tag (skill_id);

CREATE TABLE skill_image (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  skill_id SMALLINT NOT NULL REFERENCES skill (id),
  sort_order SMALLINT NOT NULL,
  src TEXT NOT NULL,
  alt TEXT NOT NULL,
  width INTEGER NOT NULL,
  height INTEGER NOT NULL
);

CREATE INDEX skill_image_skill_id_idx ON skill_image (skill_id);

CREATE TABLE blog_page (
  id SMALLINT PRIMARY KEY CHECK (id = 1),
  path TEXT NOT NULL,
  label TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL
);

CREATE TABLE work_page (
  id SMALLINT PRIMARY KEY CHECK (id = 1),
  path TEXT NOT NULL,
  label TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL
);

CREATE TABLE gallery_page (
  id SMALLINT PRIMARY KEY CHECK (id = 1),
  path TEXT NOT NULL,
  label TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL
);

CREATE TABLE gallery_image (
  id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  sort_order SMALLINT NOT NULL,
  src TEXT NOT NULL,
  alt TEXT NOT NULL,
  orientation TEXT NOT NULL CHECK (orientation IN ('horizontal', 'vertical'))
);

GRANT CONNECT ON DATABASE portfolio TO portfolio_app;
GRANT USAGE ON SCHEMA public TO portfolio_app;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO portfolio_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO portfolio_app;
