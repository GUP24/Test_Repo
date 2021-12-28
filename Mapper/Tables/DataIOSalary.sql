IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOSalary]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOSalary]
	

CREATE TABLE [dbo].[DataIOSalary](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('SA'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[NextYearRecordFlag]			int NULL,
	[SalaryName]					varchar(50) NULL,
	[SalaryValue]					decimal NULL,
	[SalaryBeginDate]				smalldatetime NULL,
	[SalaryEndDate]					smalldatetime NULL,
	[SalaryPaidDate]				smalldatetime NULL,
	CONSTRAINT [PK_DataIOSalary] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOSalary ON DataIOSalary (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOSalary]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOSalary]
	

CREATE TABLE [dbo].[ArchiveDataIOSalary](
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

	[NextYearRecordFlag]			int NULL,
	[SalaryName]					varchar(50) NULL,
	[SalaryValue]					decimal NULL,
	[SalaryBeginDate]				smalldatetime NULL,
	[SalaryEndDate]					smalldatetime NULL,
	[SalaryPaidDate]				smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOSalary ON ArchiveDataIOSalary (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOSalaryHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOSalaryHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOSalaryHistory](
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

	[NextYearRecordFlag]			int NULL,
	[SalaryName]					varchar(50) NULL,
	[SalaryValue]					decimal NULL,
	[SalaryBeginDate]				smalldatetime NULL,
	[SalaryEndDate]					smalldatetime NULL,
	[SalaryPaidDate]				smalldatetime NULL,
	CONSTRAINT [PK_ArchiveDataIOSalaryHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOSalaryHistory ON ArchiveDataIOSalaryHistory (mapJobID, mapDirectionFlag, mapClientID)
