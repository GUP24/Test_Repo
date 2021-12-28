IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[mapClientGroup]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[mapClientGroup]
	

CREATE TABLE [dbo].[mapClientGroup](
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapDataChangeUserID]			varchar(50) NOT NULL DEFAULT (system_user),
	[mapClientGroupID]				int NOT NULL PRIMARY KEY,
	[mapClientGroupName]			varchar(255) NOT NULL,
	[ClientGroupSize]				varchar(50) NULL,
	[ClientGroupLifeQty]			int NULL,
	[ClientGroupPremium]			decimal NULL
)