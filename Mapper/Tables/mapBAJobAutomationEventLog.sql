/****** Object:  Table [dbo].[mapBAJobAutomationEventLog]    Script Date: 04/04/2013 11:43:09 ******/
CREATE TABLE [dbo].[mapBAJobAutomationEventLog](
	[EventID] [decimal](18, 0) IDENTITY(1,1) NOT NULL,
	[mapJobsID] [int] NOT NULL,
	[DataChangeDate] [datetime] NOT NULL,
	[FileName] [varchar](500) NULL,
	[FileState] [varchar](50) NULL,
	[Directory] [varchar](255) NULL,
	[QueueID] [int] NULL,
	[UserId] [varchar](50) NULL,
 CONSTRAINT [PK_mapBAJobAutomationEventLog] PRIMARY KEY NONCLUSTERED 
(
	[EventID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]

GO

EXEC DBA.StageToDbo

GO



