/*********************************
4/14/2003	Modified 	Christopher Richards
			Change float type to decimal datatype
*********************************/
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
	[EmployersID] [int] NOT NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[TerminationAssignmentDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[EstPCP1Patient] [tinyint] NOT NULL ,
	[EstPCP2Patient] [tinyint] NOT NULL ,
	[AssignmentDate] [smalldatetime] NOT NULL ,
	[OverageCoverageFlag] [tinyint] NOT NULL ,
	[PriorCoverageMonth] [int] NULL ,
	[ReasonID] [int] NULL ,
	[ReasonText] [varchar] (256) NULL ,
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
	[TerminationAssignmentDate] [smalldatetime] NULL ,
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
	[EstPCP1Patient] [tinyint] NOT NULL ,
	[EstPCP2Patient] [tinyint] NOT NULL ,
	[AssignmentDate] [smalldatetime] NOT NULL ,
	[PayPeriodCostPre] [decimal] (18,2) NOT NULL ,
	[PayPeriodCostPost] [decimal] (18,2) NOT NULL ,
	[GoalAmount] [decimal] (18,2) NOT NULL ,
	[MonthlyCostPre] [decimal] (18,2) NOT NULL ,
	[MonthlyCostPost] [decimal] (18,2) NOT NULL ,
	[MonthlyPremium] [decimal] (18,2) NOT NULL ,
	[Volume] [decimal] (18,2) NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[Rate] [decimal] (18,4) NOT NULL ,
	[RatePer] [decimal] (18,2) NOT NULL ,
	[TaxFlag] [tinyint] NOT NULL ,
	[BillingCode] [varchar] (50) NULL ,
	[ReasonID] [int] NULL ,
	[ReasonText] [varchar] (256) NULL ,
	[PriorCoverageMonth] [int] NULL ,
	[DataChangeDate] [RecordChangeDate] NOT NULL ,
	[AuditLogonID] [int] NOT NULL 
)
GO

EXEC sp_bindefault N'[dbo].[CurentDate]', N'[ConsolidatedDepCoverage].[DataChangeDate]'
GO

EXEC sp_bindefault N'[dbo].[CurentDate]', N'[ConsolidatedPerCoverage].[DataChangeDate]'
GO
