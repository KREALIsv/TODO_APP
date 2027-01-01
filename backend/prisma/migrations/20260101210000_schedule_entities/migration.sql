-- CreateTable
CREATE TABLE "schedule_groups" (
    "id" VARCHAR(64) NOT NULL,
    "user_id" UUID NOT NULL,
    "name" VARCHAR(255) NOT NULL,
    "color_id" VARCHAR(32),
    "payload" JSONB,
    "server_revision" BIGINT NOT NULL,
    "server_updated_at" TIMESTAMPTZ(6) NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),

    CONSTRAINT "schedule_groups_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "schedule_blocks" (
    "id" VARCHAR(64) NOT NULL,
    "user_id" UUID NOT NULL,
    "group_id" VARCHAR(64) NOT NULL,
    "title" VARCHAR(255) NOT NULL,
    "payload" JSONB,
    "server_revision" BIGINT NOT NULL,
    "server_updated_at" TIMESTAMPTZ(6) NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(6),

    CONSTRAINT "schedule_blocks_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "schedule_groups_user_id_server_updated_at_idx" ON "schedule_groups"("user_id", "server_updated_at");

-- CreateIndex
CREATE UNIQUE INDEX "schedule_groups_user_id_id_key" ON "schedule_groups"("user_id", "id");

-- CreateIndex
CREATE INDEX "schedule_blocks_user_id_group_id_idx" ON "schedule_blocks"("user_id", "group_id");

-- CreateIndex
CREATE INDEX "schedule_blocks_user_id_server_updated_at_idx" ON "schedule_blocks"("user_id", "server_updated_at");

-- CreateIndex
CREATE UNIQUE INDEX "schedule_blocks_user_id_id_key" ON "schedule_blocks"("user_id", "id");

-- AddForeignKey
ALTER TABLE "schedule_groups" ADD CONSTRAINT "schedule_groups_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "schedule_blocks" ADD CONSTRAINT "schedule_blocks_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
