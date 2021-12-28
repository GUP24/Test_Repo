/****** Object:  Table [dbo].[DataIn834EC]    Script Date: 01/05/2011 11:35:21 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
SET ANSI_PADDING ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[DataIn834EC]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[DataIn834EC](
	[mapEmployersID] [int] NULL,
	[mapJobsID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[RecordID] [numeric](18, 0) IDENTITY(1,1) NOT NULL,
	[EmployeeID] [int] NULL,
	[SubscriberMapperID] [uniqueidentifier] NULL,
	[IsSubscriber] [tinyint] NULL,
	[PersonsMapperID] [uniqueidentifier] NULL,
	[DependentsMapperID] [uniqueidentifier] NULL,
	[MapperID] [uniqueidentifier] NULL,
	[mapLoopID] [int] NULL,
	[mapSegmentID] [int] NULL,
	[mapDMTableID] [int] NULL,
	[LoopRepeatCount] [int] NULL,
	[SegmentRepeatCount] [int] NULL,
	[IsaRecordID] [numeric](18, 0) NULL,
	[GsRecordID] [numeric](18, 0) NULL,
	[StRecordID] [numeric](18, 0) NULL,
	[ParentRecordID] [numeric](18, 0) NULL,
	[EC_01_Pay_Type] [varchar](10) NULL,
	[EC_02_Employment_Class_Code] [varchar](10) NULL,
	[EC_03_Employment_Class_Code2] [varchar](10) NULL,
	[EC_04_Percent] [varchar](10) NULL,
	[EC_05_Information_Status_Code] [varchar](1) NULL,
	[EC_06_Grade_Level] [varchar](10) NULL,
	[ProductBAFFCode] [varchar](30) NULL,
	[OptionBAFFCode] [varchar](30) NULL,
	[CoverageLevelBAFFCode] [varchar](30) NULL,
	[AdditionalInformation] [varchar](255) NULL,
	[CampusProductsID] [int] NULL,
	[CampusOptionsID] [int] NULL,
	[CampuseeCoverageLevelsID] [int] NULL,
	[ProcessOrder] [int] NULL,
	[IncludeInFile] [tinyint] NULL,
	[ArchiveData] [tinyint] NULL,
	[ErrorFlag] [int] NULL,
	[ActionFlag] [varchar](5) NULL
) ON [PRIMARY]
END
GO
SET ANSI_PADDING OFF
GO

/****** Object:  Index [IDX1]    Script Date: 01/05/2011 11:35:21 ******/
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[dbo].[DataIn834EC]') AND name = N'IDX1')
CREATE NONCLUSTERED INDEX [IDX1] ON [dbo].[DataIn834EC] 
(
	[mapJobsID] ASC,
	[ParentRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]