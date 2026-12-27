BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "player" (
    "id" bigserial PRIMARY KEY,
    "roomId" bigint NOT NULL,
    "userId" text NOT NULL,
    "name" text NOT NULL,
    "score" bigint NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "player_room_user_idx" ON "player" USING btree ("roomId", "userId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "room" (
    "id" bigserial PRIMARY KEY,
    "code" text NOT NULL,
    "hostId" text NOT NULL,
    "status" text NOT NULL,
    "gameId" text NOT NULL,
    "duplicatePoints" bigint NOT NULL,
    "version" bigint NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "room_code_idx" ON "room" USING btree ("code");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "round" (
    "id" bigserial PRIMARY KEY,
    "roomId" bigint NOT NULL,
    "number" bigint NOT NULL,
    "stateJson" text NOT NULL,
    "deadline" timestamp without time zone
);

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "player"
    ADD CONSTRAINT "player_fk_0"
    FOREIGN KEY("roomId")
    REFERENCES "room"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "round"
    ADD CONSTRAINT "round_fk_0"
    FOREIGN KEY("roomId")
    REFERENCES "room"("id")
    ON DELETE NO ACTION
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR gwarere
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('gwarere', '20261226193744145', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261226193744145', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261015164015382', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261015164015382', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20260924105232991', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260924105232991', "timestamp" = now();


COMMIT;
