IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id = object_id(N'[dbo].[DataOutpbFarmingtonBenInstr]')
	and	Type = 'u')
	DROP TABLE [dbo].[DataOutpbFarmingtonBenInstr]

CREATE TABLE [dbo].[DataOutpbFarmingtonBenInstr](
	[mapEmployersID] [int] NULL,
	[mapJobsID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[RecordID] [numeric](18, 0) IDENTITY(1,1) NOT NULL,
	[PersonID] [int] NULL,
	[EmployerID] [int] NULL,
	[PeriodID] [int] NULL,
	[BenefitID] [int] NULL,
	[DependentID] [int] NULL,
	[AuditLogonID] [int] NULL,
	[EmployeeSSN] [varchar](22) NULL,
	[DependentNumber] [varchar](25) NULL,
	[CategoryDescription] [varchar](200) NULL,
	[CoverageDescription] [varchar](200) NULL,
	[PrimaryContingent] [varchar](5) NULL,
	[DistributionInstructions] [varchar](255) NULL,
	[SpecialInstructions] [varchar](255) NULL,
	[ProcessOrder] [int] NULL,
	[IncludeInFile] [tinyint] NULL,
	[BenefitTypeID] [int] NULL,
	[RelationTypeID] [int] NULL,
	[ArchiveData] [tinyint] NULL,
	[ErrorFlag] [int] NULL,
	[ActionFlag] [varchar](5) NULL,	
	 CONSTRAINT [PK_DataOutpbFarmingtonBenInstr] PRIMARY KEY NONCLUSTERED 
(
	[RecordID] ASC
) ON [PRIMARY]
)



