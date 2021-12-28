
CREATE TABLE [dbo].[DataIOPayDedDetailCC](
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
	
	[PayrollEmployeeID]			[varchar](20) NULL,
	[PayrollEmployeeRecInd]		[varchar](10) NULL,
	[PayrollEmployeeDrawAmount] [varchar](15) NULL,
	[PayrollSpouseEffDate]		[varchar](25) NULL,
	[Filler1]					[varchar](15) NULL,
	[PayrollEmployeeName]		[varchar](50) NULL,
	[Filler2]					[varchar](30) NULL,
	[PayrollRecordType]			[varchar](10) NULL,
 CONSTRAINT [PK_DataIOPayDedDetailCC] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 90) ON [PRIMARY]
) ON [PRIMARY]



CREATE TABLE [dbo].[ArchiveDataIOPayDedDetailCC](
	[mapRecordID]				[bigint] NOT NULL,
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
	
	[PayrollEmployeeID]			[varchar](20) NULL,
	[PayrollEmployeeRecInd]		[varchar](10) NULL,
	[PayrollEmployeeDrawAmount] [varchar](15) NULL,
	[PayrollSpouseEffDate]		[varchar](25) NULL,
	[Filler1]					[varchar](15) NULL,
	[PayrollEmployeeName]		[varchar](50) NULL,
	[Filler2]					[varchar](30) NULL,
	[PayrollRecordType]			[varchar](10) NULL,
 CONSTRAINT [PK_ArchiveDataIOPayDedDetailCC] PRIMARY KEY CLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]



CREATE TABLE [dbo].[ArchiveDataIOPayDedDetailCCHistory](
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
	
	[PayrollEmployeeID]			[varchar](20) NULL,
	[PayrollEmployeeRecInd]		[varchar](10) NULL,
	[PayrollEmployeeDrawAmount] [varchar](15) NULL,
	[PayrollSpouseEffDate]		[varchar](25) NULL,
	[Filler1]					[varchar](15) NULL,
	[PayrollEmployeeName]		[varchar](50) NULL,
	[Filler2]					[varchar](30) NULL,
	[PayrollRecordType]			[varchar](10) NULL,
 CONSTRAINT [PK_ArchiveDataIOPayDedDetailCCHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]