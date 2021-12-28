IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[mapJobDataConfig]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[mapJobDataConfig]
	
	
CREATE TABLE [dbo].[mapJobDataConfig](
	[mapJobDataConfigID]			[int] IDENTITY(1,1) NOT NULL,
	[mapClientID]					[int] NOT NULL,
	[mapJobID]						[int] NOT NULL,
	[BenefitID]						[varchar](50) NULL,
	[PlanID]						[varchar](50) NULL,
	[TierID]						[varchar](50) NULL,
	[CoverageBeginDate]				[smalldatetime] NULL,
	[CoverageEndDate]				[smalldatetime] NULL,
	[ActiveConfiguration]			[bit] NULL,
	[DataChangeDate]				[dbo].[RecordChangeDate] NULL,
	[AuditLogonID]					[varchar](50) NULL,
	
	CONSTRAINT [PK_mapJobDataConfig] PRIMARY KEY CLUSTERED 
(
	[mapJobDataConfigID] ASC
)ON [PRIMARY]
)



