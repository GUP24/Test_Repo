if exists (select * from sysobjects where id = object_id(N'[dbo].[ConsolidatedDepCoverageHistory]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table [dbo].[ConsolidatedDepCoverageHistory]
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[ConsolidatedPerCoverageHistory]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table [dbo].[ConsolidatedPerCoverageHistory]
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[ConsolidatedDepCoverage]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table [dbo].[ConsolidatedDepCoverage]
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[ConsolidatedPerCoverage]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table [dbo].[ConsolidatedPerCoverage]
GO

CREATE TABLE [dbo].[ConsolidatedDepCoverage] (
	[DependentCoveragesID] [int] NOT NULL ,
	[DependentsID] [int] NOT NULL ,
	[PersonsCoverageID] [int] NOT NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[OverageCoverageFlag] [tinyint] NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[DataChangeDate] [RecordChangeDate] NOT NULL ,
	[AuditLogonID] [int] NOT NULL 
)
GO


CREATE TABLE [dbo].[ConsolidatedPerCoverage] (
	[PersonsCoverageID] [int] NOT NULL ,
	[PersonsID] [int] NOT NULL ,
	[ProductsID] [int] NOT NULL ,
	[OptionsID] [int] NOT NULL ,
	[EmployersID] [int] NOT NULL ,
	[eeCoverageLevelsID] [int] NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CarrierStartDate] [smalldatetime] NULL ,
	[CarrierTerminationDate] [smalldatetime] NULL ,
	[ProdOptCovTerminationDate] [smalldatetime] NULL ,
	[CoverageCostChangeDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[PayPeriodCostPre] [float] NOT NULL ,
	[PayPeriodCostPost] [float] NOT NULL ,
	[GoalAmount] [float] NOT NULL ,
	[MonthlyCostPre] [float] NOT NULL ,
	[MonthlyCostPost] [float] NOT NULL ,
	[MonthlyPremium] [float] NOT NULL ,
	[Volume] [float] NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[Rate] [float] NOT NULL ,
	[TaxFlag] [tinyint] NOT NULL ,
	[DataChangeDate] [RecordChangeDate] NOT NULL ,
	[AuditLogonID] [int] NOT NULL 
)
GO

EXEC sp_bindefault N'[dbo].[CurentDate]', N'[ConsolidatedDepCoverage].[DataChangeDate]'
GO

EXEC sp_bindefault N'[dbo].[CurentDate]', N'[ConsolidatedPerCoverage].[DataChangeDate]'
GO
