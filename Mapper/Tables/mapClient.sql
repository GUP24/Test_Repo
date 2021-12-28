IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[mapClient]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[mapClient]
	

CREATE TABLE [dbo].[mapClient](
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapDataChangeUserID]			varchar(50) NOT NULL DEFAULT (system_user),
	[mapClientID]					int NOT NULL PRIMARY KEY,
	[mapClientName]					varchar(255) NOT NULL,
	[mapClientGroupID]				int NOT NULL,
)