/********************************
	DataIOGenericMappingLookup
********************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOGenericMappingLookup]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOGenericMappingLookup]
	

CREATE TABLE [dbo].[DataIOGenericMappingLookup](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapSystemID]					int NULL,
	[mapClientID]					int NULL,
	
	[Key1Name]						varchar(100) NULL,
	[Key1Value]						varchar(100) NULL,
	[Key2Name]						varchar(100) NULL,
	[Key2Value]						varchar(100) NULL,
	[Key3Name]						varchar(100) NULL,
	[Key3Value]						varchar(100) NULL,
	[Key4Name]						varchar(100) NULL,
	[Key4Value]						varchar(100) NULL,
	[Key5Name]						varchar(100) NULL,
	[Key5Value]						varchar(100) NULL,
	[Key6Name]						varchar(100) NULL,
	[Key6Value]						varchar(100) NULL,
	[Key7Name]						varchar(100) NULL,
	[Key7Value]						varchar(100) NULL,
	[Key8Name]						varchar(100) NULL,
	[Key8Value]						varchar(100) NULL,
	[Key9Name]						varchar(100) NULL,
	[Key9Value]						varchar(100) NULL,
	[Key10Name]						varchar(100) NULL,
	[Key10Value]					varchar(100) NULL,
	[MappingName]					varchar(100) NULL,
	[MappingValue]					varchar(100) NULL,
	CONSTRAINT [PK_DataIOGenericMappingLookup] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOGenericMappingLookup ON DataIOGenericMappingLookup (mapJobID)