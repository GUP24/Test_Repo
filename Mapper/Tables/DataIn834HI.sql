/****** Object:  Table [dbo].[DataIn834HI]    Script Date: 01/05/2011 11:36:09 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
SET ANSI_PADDING ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[DataIn834HI]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[DataIn834HI](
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
	[HI_C022_01_Code_List_Qualfier] [varchar](5) NULL,
	[HI_C022_02_Industry_Code] [varchar](50) NULL,
	[HI_C022_03_Date_Qualfier] [varchar](5) NULL,
	[HI_C022_04_Date_Time] [varchar](50) NULL,
	[HI_C022_05_Monetary_Amount] [varchar](10) NULL,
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