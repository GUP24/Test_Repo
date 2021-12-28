IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[mapSystem]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[mapSystem]
	

CREATE TABLE [dbo].[mapSystem](
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapDataChangeUserID]			varchar(50) NOT NULL DEFAULT (system_user),
	[mapSystemID]					int NOT NULL PRIMARY KEY,
	[mapSystemName]					varchar(255) NOT NULL,
	[UnumAppID]						varchar(255) NULL
)