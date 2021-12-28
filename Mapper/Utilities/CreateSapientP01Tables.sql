if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[ArchiveDataOutSapientP01WeeklyPayroll]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table [dbo].[ArchiveDataOutSapientP01WeeklyPayroll]
GO

if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[ArchiveDataOutSapientP01WeeklyPayrollHistory]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table [dbo].[ArchiveDataOutSapientP01WeeklyPayrollHistory]
GO

if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DataOutSapientP01WeeklyPayroll]') and OBJECTPROPERTY(id, N'IsUserTable') = 1)
drop table [dbo].[DataOutSapientP01WeeklyPayroll]
GO

CREATE TABLE [dbo].[ArchiveDataOutSapientP01WeeklyPayroll] (
	[mapEmployersID] [int] NULL ,
	[mapJobsID] [int] NULL ,
	[mapFileLoadLogID] [int] NULL ,
	[RecordID] [int] NULL ,
	[PersonsID] [int] NULL ,
	[PersonsMapperID] [uniqueidentifier] NULL ,
	[DependentsMapperID] [uniqueidentifier] NULL ,
	[OrgField2ID] [varchar] (50) NULL ,
	[ProductsID] [varchar] (3) NULL ,
	[OptionsID] [varchar] (3) NULL ,
	[CoverageEndDate] [varchar] (25) NULL ,
	[eePersonStatusID] [varchar] (2) NULL ,
	[PSIDBatchName] [varchar] (50) NULL ,
	[EmployeeClockNumber] [varchar] (30) NULL ,
	[DeductionCode] [varchar] (10) NULL ,
	[DeductionAmount] [varchar] (10) NULL ,
	[S1Code] [varchar] (3) NULL ,
	[S2Code] [varchar] (3) NULL ,
	[S3Code] [varchar] (3) NULL ,
	[ErrorFlag] [int] NULL ,
	[ActionFlag] [varchar] (5) NULL 
) ON [PRIMARY]
GO

CREATE TABLE [dbo].[ArchiveDataOutSapientP01WeeklyPayrollHistory] (
	[mapEmployersID] [int] NULL ,
	[mapJobsID] [int] NULL ,
	[mapFileLoadLogID] [int] NULL ,
	[RecordID] [int] NULL ,
	[PersonsID] [int] NULL ,
	[PersonsMapperID] [uniqueidentifier] NULL ,
	[DependentsMapperID] [uniqueidentifier] NULL ,
	[OrgField2ID] [varchar] (50) NULL ,
	[ProductsID] [varchar] (3) NULL ,
	[OptionsID] [varchar] (3) NULL ,
	[CoverageEndDate] [varchar] (25) NULL ,
	[eePersonStatusID] [varchar] (2) NULL ,
	[PSIDBatchName] [varchar] (50) NULL ,
	[EmployeeClockNumber] [varchar] (30) NULL ,
	[DeductionCode] [varchar] (10) NULL ,
	[DeductionAmount] [varchar] (10) NULL ,
	[S1Code] [varchar] (3) NULL ,
	[S2Code] [varchar] (3) NULL ,
	[S3Code] [varchar] (3) NULL ,
	[ErrorFlag] [int] NULL ,
	[ActionFlag] [varchar] (5) NULL 
) ON [PRIMARY]
GO

CREATE TABLE [dbo].[DataOutSapientP01WeeklyPayroll] (
	[mapEmployersID] [int] NULL ,
	[mapJobsID] [int] NULL ,
	[mapFileLoadLogID] [int] NULL ,
	[RecordID] [int] IDENTITY (1, 1) NOT NULL ,
	[PersonsID] [int] NULL ,
	[PersonsMapperID] [uniqueidentifier] NULL ,
	[DependentsMapperID] [uniqueidentifier] NULL ,
	[OrgField2ID] [varchar] (50) NULL ,
	[ProductsID] [varchar] (3) NULL ,
	[OptionsID] [varchar] (3) NULL ,
	[CoverageEndDate] [varchar] (25) NULL ,
	[eePersonStatusID] [varchar] (2) NULL ,
	[PSIDBatchName] [varchar] (50) NULL ,
	[EmployeeClockNumber] [varchar] (30) NULL ,
	[DeductionCode] [varchar] (10) NULL ,
	[DeductionAmount] [varchar] (10) NULL ,
	[S1Code] [varchar] (3) NULL ,
	[S2Code] [varchar] (3) NULL ,
	[S3Code] [varchar] (3) NULL ,
	[ErrorFlag] [int] NULL ,
	[ActionFlag] [varchar] (5) NULL 
) ON [PRIMARY]
GO

