IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOPayDedDetailAA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOPayDedDetailAA]

CREATE TABLE [dbo].[DataIOPayDedDetailAA](
	[mapRecordID]				[bigint] IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]			[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]					[int] NOT NULL,
	[mapJobRunLogID]			[int] NOT NULL,
	[mapDirectionFlag]			[int] NOT NULL DEFAULT (1),
	[mapSystemID]				[int] NOT NULL,
	[mapClientID]				[int] NOT NULL,
	[mapRecordType]				[varchar](10) NULL,
	[mapActionCode]				[varchar](10) NULL,
	[mapErrorCode]				[int] NULL,
	
	[PayrollEmployeeID]				[varchar](20) NULL,
	[Filler1]						[varchar](10) NULL,
	[PayrollEmployeeDrawAmount]		[varchar](15) NULL,
	[Filler2]						[varchar](10) NULL,
	[PayrollRecordType]				[varchar](10) NULL,
	[BillGroupIdentifier]			[varchar](9) NULL,
	[PolicyNumber]					[varchar](12) NULL,
	[BillFromDate]					[varchar](10) NULL,
	[BillToDate]					[varchar](10) NULL,
	[EmployeeName]					[varchar](45) NULL,
 CONSTRAINT [PK_DataIOPayDedDetailAA] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 90) ON [PRIMARY]
) ON [PRIMARY]



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOPayDedDetailAA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOPayDedDetailAA]

CREATE TABLE [dbo].[ArchiveDataIOPayDedDetailAA](
	[mapRecordID]					bigint NOT NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL,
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
	
	[PayrollEmployeeID]				[varchar](20) NULL,
	[Filler1]						[varchar](10) NULL,
	[PayrollEmployeeDrawAmount]		[varchar](15) NULL,
	[Filler2]						[varchar](10) NULL,
	[PayrollRecordType]				[varchar](10) NULL,
	[BillGroupIdentifier]			[varchar](9) NULL,
	[PolicyNumber]					[varchar](12) NULL,
	[BillFromDate]					[varchar](10) NULL,
	[BillToDate]					[varchar](10) NULL,
	[EmployeeName]					[varchar](45) NULL,
 CONSTRAINT [PK_ArchiveDataIOPayDedDetailAA] PRIMARY KEY CLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOPayDedDetailAAHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOPayDedDetailAAHistory]

CREATE TABLE [dbo].[ArchiveDataIOPayDedDetailAAHistory](
	[mapRecordID]				[bigint] IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate]		[smalldatetime] NULL,
	[mapArchiveEndDate]			[smalldatetime] NULL,
	[mapDataChangeDate]			[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]					[int] NOT NULL,
	[mapJobRunLogID]			[int] NOT NULL,
	[mapDirectionFlag]			[int] NOT NULL,
	[mapSystemID]				[int] NOT NULL,
	[mapClientID]				[int] NOT NULL,
	[mapRecordType]				[varchar](10) NULL,
	[mapActionCode]				[varchar](10) NULL,
	[mapErrorCode]				[int] NULL,
	[mapArchiveBeginLogID]		[int] NOT NULL,
	[mapArchiveEndLogID]		[int] NOT NULL,
	[mapArchiveDeleteLogID]		[int] NULL,
	[mapArchiveIsCurrent]		[bit] NOT NULL,
	[mapArchiveIsDeleted]		[bit] NOT NULL,
	
	[PayrollEmployeeID]				[varchar](20) NULL,
	[Filler1]						[varchar](10) NULL,
	[PayrollEmployeeDrawAmount]		[varchar](15) NULL,
	[Filler2]						[varchar](10) NULL,
	[PayrollRecordType]				[varchar](10) NULL,
	[BillGroupIdentifier]			[varchar](9) NULL,
	[PolicyNumber]					[varchar](12) NULL,
	[BillFromDate]					[varchar](10) NULL,
	[BillToDate]					[varchar](10) NULL,
	[EmployeeName]					[varchar](45) NULL,
 CONSTRAINT [PK_ArchiveDataIOPayDedDetailAAHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]