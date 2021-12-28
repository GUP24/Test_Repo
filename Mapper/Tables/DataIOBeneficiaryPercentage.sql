IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOBeneficiaryPercentage]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOBeneficiaryPercentage]
	

CREATE TABLE [dbo].[DataIOBeneficiaryPercentage](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('BP'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,
	[ProductCode]					varchar(50) NULL,
	[PlanID]						varchar(50) NULL,
	[PrimaryFlag]					int NULL,
	[Percentage]					decimal NULL,
	[AssignmentDate]				smalldatetime NULL,
	CONSTRAINT [PK_DataIOBeneficiaryPercentage] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)





CREATE CLUSTERED INDEX IX_DataIOBeneficiaryPercentage ON DataIOBeneficiaryPercentage (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOBeneficiaryPercentage]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOBeneficiaryPercentage]
	

CREATE TABLE [dbo].[ArchiveDataIOBeneficiaryPercentage](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL,
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('BP'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[ProductCode]					varchar(50) NULL,
	[PlanID]						varchar(50) NULL,
	[PrimaryFlag]					int NULL,
	[Percentage]					decimal NULL,
	[AssignmentDate]				smalldatetime NULL,
	CONSTRAINT [PK_ArchiveDataIOBeneficiaryPercentage] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOBeneficiaryPercentage ON ArchiveDataIOBeneficiaryPercentage (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOBeneficiaryPercentageHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOBeneficiaryPercentageHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOBeneficiaryPercentageHistory](
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL,
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('BP'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[ProductCode]					varchar(50) NULL,
	[PlanID]						varchar(50) NULL,
	[PrimaryFlag]					int NULL,
	[Percentage]					decimal NULL,
	[AssignmentDate]				smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOBeneficiaryPercentageHistory ON ArchiveDataIOBeneficiaryPercentageHistory (mapJobID, mapDirectionFlag, mapClientID)