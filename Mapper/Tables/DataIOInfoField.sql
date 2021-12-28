IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOInfoField]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOInfoField]
	

CREATE TABLE [dbo].[DataIOInfoField](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('IF'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[InfoFieldName]					varchar(255) NULL,
	[InfoFieldValue]				varchar(255) NULL,
	[InfoFieldDate]					smalldatetime NULL,
	CONSTRAINT [PK_DataIOInfoField] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOInfoField ON DataIOInfoField (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOInfoField]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOInfoField]
	

CREATE TABLE [dbo].[ArchiveDataIOInfoField](
	[mapRecordID]					bigint NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID]			int NOT NULL,
	[mapArchiveEndLogID]			int NOT NULL,
	[mapArchiveDeleteLogID]			int NULL,
	[mapArchiveIsCurrent]			bit NOT NULL,
	[mapArchiveIsDeleted]			bit NOT NULL,
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[InfoFieldName]					varchar(255) NULL,
	[InfoFieldValue]				varchar(255) NULL,
	[InfoFieldDate]					smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOInfoField ON ArchiveDataIOInfoField (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOInfoFieldHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOInfoFieldHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOInfoFieldHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID]			int NOT NULL,
	[mapArchiveEndLogID]			int NOT NULL,
	[mapArchiveDeleteLogID]			int NULL,
	[mapArchiveIsCurrent]			bit NOT NULL,
	[mapArchiveIsDeleted]			bit NOT NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[InfoFieldName]					varchar(255) NULL,
	[InfoFieldValue]				varchar(255) NULL,
	[InfoFieldDate]					smalldatetime NULL,
	CONSTRAINT [PK_ArchiveDataIOInfoFieldHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOInfoFieldHistory ON ArchiveDataIOInfoFieldHistory (mapJobID, mapDirectionFlag, mapClientID)