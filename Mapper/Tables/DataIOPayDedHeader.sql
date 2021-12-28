
CREATE TABLE [dbo].[DataIOPayDedHeader](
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
	
	[PayrollLOB]				[varchar](10) NULL,
	[PayrollCompanyID]			[varchar](15) NULL,
	[PayrollCycleDate]			[varchar](25) NULL,
	[Filler1]					[varchar](10) NULL,
	[PayrollInsuredCnt]			[varchar](15) NULL,
	[Filler2]					[varchar](10) NULL,
	[PayrollInvoice]			[varchar](15) NULL,
	[Filler3]					[varchar](10) NULL,
	[PayrollBillFromDate]		[varchar](25) NULL,
	[PayrollBillToDate]			[varchar](25) NULL,
	[PayrollDeliveryLayout]		[varchar](10) NULL,
	[PayrollEmployeeDrawAmtHdr] [varchar](15) NULL,
	[Filler4]					[varchar](10) NULL,
	[PayrollHdrRecordCnt]		[varchar](15) NULL,
	[Filler5]					[varchar](10) NULL,
	[PayrollHdrControlNbr]		[varchar](15) NULL,
 CONSTRAINT [PK_DataIOPayDedHeader] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 90) ON [PRIMARY]
) ON [PRIMARY]



CREATE TABLE [dbo].[ArchiveDataIOPayDedHeader](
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
	
	[PayrollLOB]				[varchar](10) NULL,
	[PayrollCompanyID]			[varchar](15) NULL,
	[PayrollCycleDate]			[varchar](25) NULL,
	[Filler1]					[varchar](10) NULL,
	[PayrollInsuredCnt]			[varchar](15) NULL,
	[Filler2]					[varchar](10) NULL,
	[PayrollInvoice]			[varchar](15) NULL,
	[Filler3]					[varchar](10) NULL,
	[PayrollBillFromDate]		[varchar](25) NULL,
	[PayrollBillToDate]			[varchar](25) NULL,
	[PayrollDeliveryLayout]		[varchar](10) NULL,
	[PayrollEmployeeDrawAmtHdr] [varchar](15) NULL,
	[Filler4]					[varchar](10) NULL,
	[PayrollHdrRecordCnt]		[varchar](15) NULL,
	[Filler5]					[varchar](10) NULL,
	[PayrollHdrControlNbr]		[varchar](15) NULL,
 CONSTRAINT [PK_ArchiveDataIOPayDedHeader] PRIMARY KEY CLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]




CREATE TABLE [dbo].[ArchiveDataIOPayDedHeaderHistory](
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
	
	[PayrollLOB]				[varchar](10) NULL,
	[PayrollCompanyID]			[varchar](15) NULL,
	[PayrollCycleDate]			[varchar](25) NULL,
	[Filler1]					[varchar](10) NULL,
	[PayrollInsuredCnt]			[varchar](15) NULL,
	[Filler2]					[varchar](10) NULL,
	[PayrollInvoice]			[varchar](15) NULL,
	[Filler3]					[varchar](10) NULL,
	[PayrollBillFromDate]		[varchar](25) NULL,
	[PayrollBillToDate]			[varchar](25) NULL,
	[PayrollDeliveryLayout]		[varchar](10) NULL,
	[PayrollEmployeeDrawAmtHdr] [varchar](15) NULL,
	[Filler4]					[varchar](10) NULL,
	[PayrollHdrRecordCnt]		[varchar](15) NULL,
	[Filler5]					[varchar](10) NULL,
	[PayrollHdrControlNbr]		[varchar](15) NULL,
 CONSTRAINT [PK_ArchiveDataIOPayDedHeaderHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]