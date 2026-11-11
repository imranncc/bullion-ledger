CREATE TABLE `deliveries` (
	`alert_id` text PRIMARY KEY NOT NULL,
	`delivered_at` text NOT NULL,
	FOREIGN KEY (`alert_id`) REFERENCES `alerts`(`id`) ON UPDATE no action ON DELETE no action
);
