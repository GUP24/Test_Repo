
CREATE TABLE [dbo].[mapJobsTrackChanges](
	[mapJobsID] [int] NOT NULL,
	[mapTablesID] [int] NOT NULL,
	[mapFileFormatID] [int] NOT NULL,
	[mapRecordType] [varchar](10) NULL,
	[NewFlag] [char](5) NULL,
	[ChangedFlag] [char](5) NULL,
	[TermedFlag] [char](5) NULL,
	[TermedChangedFlag] [char](5) NULL,
	[AddBackTerm] [bit] NULL CONSTRAINT [DF__mapJobsTr__AddBa__1246A909]  DEFAULT ((0)),
	[AddBackTermChange] [bit] NULL CONSTRAINT [DF__mapJobsTr__AddBa__133ACD42]  DEFAULT ((0)),
	[ExcludeNewRecords] [bit] NULL CONSTRAINT [DF_mapJobsTrackChanges_ExcludeNewRecords]  DEFAULT ((0)),
	[ExcludeNewTermedRecords] [bit] NULL CONSTRAINT [DF_mapJobsTrackChanges_ExcludeNewTermedRecords]  DEFAULT ((0)),
	[IncludeNDaysTermed] [int] NULL CONSTRAINT [DF_mapJobsTrackChanges_IncludeNDaysTermed]  DEFAULT ((999999999)),
	[ExcludeFutureTerms] [bit] NOT NULL CONSTRAINT [DF_mapJobsTrackChanges_IncludeFutureTerms]  DEFAULT ((0)),
	[ArchiveJoinClause] [varchar](300) NOT NULL,
	[UpdateTermDate] [bit] NULL CONSTRAINT [DF__mapJobsTr__Updat__142EF17B]  DEFAULT ((0)),
	[TermDateFieldName] [varchar](100) NULL,
	[TermDateSourceName] [varchar](100) NULL,
	[TermDateSourceFieldName] [varchar](100) NULL,
	[TermDateSourceJoinClause] [varchar](300) NULL,
	[TermDateAddDays] [int] NULL,
	[TermDateForNulls] [smallint] NULL,
	[TermDateFormat] [int] NULL,
 CONSTRAINT [PK_mapJobsTrackChanges] PRIMARY KEY CLUSTERED 
(
	[mapJobsID] ASC,
	[mapTablesID] ASC,
	[mapFileFormatID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
SET ANSI_PADDING OFF