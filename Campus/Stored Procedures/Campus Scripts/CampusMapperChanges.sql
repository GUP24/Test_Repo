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
	[HasCOB] [tinyint] NOT NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[COBRABegin] [smalldatetime] NULL ,
	[COBRAEnd] [smalldatetime] NULL ,
	[COBRAPaidThru] [smalldatetime] NULL ,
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
	[HasCOB] [tinyint] NOT NULL ,
	[eeCoverageLevelsID] [int] NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CarrierStartDate] [smalldatetime] NULL ,
	[CarrierTerminationDate] [smalldatetime] NULL ,
	[ProdOptCovTerminationDate] [smalldatetime] NULL ,
	[CoverageCostChangeDate] [smalldatetime] NULL ,
	[COBRABegin] [smalldatetime] NULL ,
	[COBRAEnd] [smalldatetime] NULL ,
	[COBRAPaidThru] [smalldatetime] NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[PayPeriodCost] [float] NOT NULL ,
	[GoalAmount] [float] NOT NULL ,
	[MonthlyCost] [float] NOT NULL ,
	[MonthlyPremium] [float] NOT NULL ,
	[Volume] [float] NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[Rate] [float] NOT NULL ,
	[DataChangeDate] [RecordChangeDate] NOT NULL ,
	[AuditLogonID] [int] NOT NULL 
)
GO

EXEC sp_bindefault N'[dbo].[CurentDate]', N'[ConsolidatedDepCoverage].[DataChangeDate]'
GO

EXEC sp_bindefault N'[dbo].[CurentDate]', N'[ConsolidatedPerCoverage].[DataChangeDate]'
GO


   
if exists (select * from sysobjects where id = object_id(N'[dbo].[eMap_ConsolidatePerAndAppPerCov]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[eMap_ConsolidatePerAndAppPerCov]
GO


CREATE PROCEDURE dbo.eMap_ConsolidatePerAndAppPerCov (
									@RunDate smallDatetime, 
									@EmployersID int
									) 
									
AS

 
/***************************************************************************************************************
Name:  		eMap_ConsolidatePerAndAppPerCov 

Created By: 	Christopher Richards
Date:  		5/7/01
 
Purpose: 	This will consolidate the PersonCoverage and AppPersonCoverage into one 
  		table ConsolidatedPerCoverage.  It will take approved coverage records
  		that have not been syncronized, 
 
Input Vars:
 		@RunDate 	Date 	The CutOff Date that you don't want coverage records begin dates after
 		@EmployersID 	Int 	EmployersID
 		
History:
11/7/2001	Christopher Richards	Added Second Insert into TempDistinct Table to accomidate if NULL
					Save Orders are in the Group
					--It will take records with a save order over ones without.
					
					Added Goal Amount to be added from the App Table
					
5/10/2002	Christopher Richards	
			Changed the SP to work with the 4.0 Database and 4.0 Consolidated Tables
***************************************************************************************************************/
 

SET NOCOUNT ON
 

DECLARE	@TempRundate 		smalldatetime
DECLARE @PersonsCoverageID 	int

/*
	DECLARE	@RunDate 		smallDatetime
	DECLARE	@EmployersID 	int
 
	SET		@RunDate 			= '5/30/2002'
	SET		@EmployersID	= 1
*/
Set @TempRunDate = DateAdd(d, 1, @Rundate)


/**********************************************
Clear the Table
**********************************************/
--TRUNCATE TABLE	ConsolidatedPerCoverage
DELETE
FROM	ConsolidatedPerCoverage
 
CREATE	TABLE #TmpConsolidated
		(
		[PersonsCoverageID] [int] NOT NULL ,
		[PersonsID] [int] NOT NULL ,
		[ProductsID] [int] NOT NULL ,
		[OptionsID] [int] NOT NULL ,
		[EmployersID] [int] NOT NULL ,
		[HasCOB] [tinyint] NOT NULL ,
		[eeCoverageLevelsID] [int] NULL ,
		[CoverageBeginDate] [smalldatetime] NOT NULL ,
		[CoverageChangeDate] [smalldatetime] NOT NULL ,
		[CoverageEndDate] [smalldatetime] NULL ,
		[ProductStartDate] [smalldatetime] NULL ,
		[CarrierStartDate] [smalldatetime] NULL ,
		[CarrierTerminationDate] [smalldatetime] NULL ,
		[ProdOptCovTerminationDate] [smalldatetime] NULL ,
		[CoverageCostChangeDate] [smalldatetime] NULL ,
		[COBRABegin] [smalldatetime] NULL ,
		[COBRAEnd] [smalldatetime] NULL ,
		[COBRAPaidThru] [smalldatetime] NULL ,
		[eeElectionTypeID] [int] NOT NULL ,
		[eeEventID] [int] NOT NULL ,
		[EventDate] [smalldatetime] NOT NULL ,
		[PCPName1] [varchar] (100) NULL ,
		[PCPName2] [varchar] (100) NULL ,
		[PayPeriodCost] [float] NOT NULL ,
		[GoalAmount] [float] NOT NULL ,
		[MonthlyCost] [float] NOT NULL ,
		[MonthlyPremium] [float] NOT NULL ,
		[Volume] [float] NOT NULL ,
		[EmployerKey] [varchar] (30) NULL ,
		[Rate] [float] NOT NULL ,
		[DataChangeDate] smalldatetime NOT NULL ,
		[AuditLogonID] [int] NOT NULL 
		)



/**************************************************
Create the Table to hold the Latest RecordID
**************************************************/
CREATE TABLE #TempAppPersonCoverageDistinct 
		(
		PersonsCoverageID int, 
		SaveOrder int
		)

--Insert the Records in to the Temp Table 
INSERT 	INTO #TempAppPersonCoverageDistinct
SELECT  PersonsCoverageID, 
  		MAX(SaveOrder)
FROM   	AppPersonCoverage
WHERE   eeApprovalFlagID = 1
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NOT NULL
GROUP 	BY PersonsCoverageID

INSERT 	INTO #TempAppPersonCoverageDistinct
SELECT  PersonsCoverageID, 
  		SaveOrder
FROM   	AppPersonCoverage
WHERE   eeApprovalFlagID = 1
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NULL
AND 	PersonsCoverageID NOT IN 
					(
					Select 	PersonsCoverageID
					FROM 	#TempAppPersonCoverageDistinct
					)
GROUP 	BY 
		PersonsCoverageID,
		SaveOrder



/***************************************************
Get the Consoldated records into the Temp Table
***************************************************/
INSERT 	INTO 	#TmpConsolidated
SELECT	AP.[PersonsCoverageID],
		AP.[PersonsID],
		AP.[ProductsID],
		AP.[OptionsID],
		AP.[EmployersID],
		AP.[HasCOB],
		AP.[eeCoverageLevelsID],
		AP.[CoverageBeginDate],
		AP.[CoverageChangeDate],
		AP.[CoverageEndDate],
		AP.[ProductStartDate],
		AP.[CarrierStartDate],
		AP.[CarrierTerminationDate],
		AP.[ProdOptCovTerminationDate],
		AP.[CoverageCostChangeDate],
		AP.[COBRABegin],
		AP.[COBRAEnd],
		AP.[COBRAPaidThru],
		AP.[eeElectionTypeID],
		AP.[eeEventID],
		AP.[EventDate],
		AP.[PCPName1],
		AP.[PCPName2],
		AP.[PayPeriodCost],
		AP.[GoalAmount],
		AP.[MonthlyCost],
		AP.[MonthlyPremium],
		AP.[Volume],
		AP.[EmployerKey],
		AP.[Rate],
		AP.[DataChangeDate],
		AP.[AuditLogonID] 
FROM   	AppPersonCoverage AP
		INNER JOIN #TempAppPersonCoverageDistinct TCD
					ON 	AP.PersonsCoverageID = TCD.PersonsCoverageID 
					AND AP.SaveOrder = TCD.SaveOrder
WHERE  	AP.EmployersID = @EmployersID 
AND 	AP.eeApprovalFlagID = 1 
AND 	AP.CoverageChangeDate < @temprundate

 

/*****************************************************
Insert the recrods into the Consolidated Table
*****************************************************/
INSERT 	INTO ConsolidatedPerCoverage  
SELECT 	* 
FROM 	PersonCoverage 
WHERE 	EmployersID = @EmployersID 
AND 	CoverageChangeDate < @temprundate 
 
 
DELETE 
FROM 	ConsolidatedPerCoverage 
WHERE	PersonsCoverageID in 
				(
				SELECT	PersonsCoverageID 
				FROM	#TmpConsolidated
				)
 

INSERT 	INTO ConsolidatedPerCoverage 
SELECT	*
FROM	#TmpConsolidated


--select * from ConsolidatedPerCoverage


DROP TABLE #TempAppPersonCoverageDistinct
DROP TABLE #TmpConsolidated





GO


   
if exists (select * from sysobjects where id = object_id(N'[dbo].[eMap_ConsolidateDepAndAppDepCov]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[eMap_ConsolidateDepAndAppDepCov]
GO

CREATE PROCEDURE dbo.eMap_ConsolidateDepAndAppDepCov (
											@RunDate smallDatetime,  
											@EmployersID int
											) 
											
AS

/***************************************************************************************************************
Name:		eMap_ConsolidateDepAndAppDepCov	
Created By:	Christopher Richards
Date:		5/7/01

Purpose:	This will consolidate the DependentCoverage and AppDependentCoverage into one 
		table ConsolidatedPerCoverage.  It will take approved coverage records
		that have not been syncronized, 

Input Vars:
 		@RunDate 	Date 	The CutOff Date that you don't want coverage records begin dates after
 		@EmployersID 	Int 	EmployersID
 		
History:
11/7/2001	Christopher Richards	Added Second Insert into TempDistinct Table to accomidate if NULL
					Save Orders are in the Group
					--It will take records with a save order over ones without.
					
5/10/2002	Christopher Richards
			Made the SP and the Tables Campus 4.0 Compliant
***************************************************************************************************************/


SET NOCOUNT ON

DECLARE @DependentCoveragesID int
DECLARE @TempRundate Smalldatetime

/*
	DECLARE	@RunDate 		smallDatetime
	DECLARE	@EmployersID 	int
 
	SET		@RunDate 			= '5/30/2002'
	SET		@EmployersID	= 1
*/

Set @TempRunDate = DateAdd(d, 1, @Rundate)

/**********************************************
Clear the Table
**********************************************/
--TRUNCATE TABLE ConsolidatedDepCoverage
DELETE
FROM	ConsolidatedDepCoverage

/**********************************************
Create the Temp Tables
**********************************************/
CREATE TABLE [#TempAppDependentCoverage] 
	(
	[AppDepRecordID] [int] NOT NULL ,
	[DependentCoveragesID] [int] NOT NULL ,
	[DependentsID] [int] NOT NULL ,
	[PersonsCoverageID] [int] NOT NULL ,
	[HasCOB] [tinyint] NOT NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[COBRABegin] [smalldatetime] NULL ,
	[COBRAEnd] [smalldatetime] NULL ,
	[COBRAPaidThru] [smalldatetime] NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[OverageCoverageFlag] [tinyint] NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[eeApprovalFlagID] [int] NOT NULL ,
	[ApprovedBy] [varchar] (50) NULL ,
	[ApprovalDate] [smalldatetime] NULL ,
	[RejectionReason] [varchar] (255) NULL ,
	[ProofDocument] [varchar] (100) NULL ,
	[ProofSubmissionDate] [smalldatetime] NULL ,
	[SaveOrder] [int] NOT NULL ,
	[AppPersonRecordID] [int] NULL ,
	[DataChangeDate] [smalldatetime] NOT NULL ,
	[AuditLogonID] [int] NOT NULL 
	)


CREATE TABLE [#TmpConsolidated1] 
	(
	[DependentCoveragesID] [int] NOT NULL ,
	[DependentsID] [int] NOT NULL ,
	[PersonsCoverageID] [int] NOT NULL ,
	[HasCOB] [tinyint] NOT NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[COBRABegin] [smalldatetime] NULL ,
	[COBRAEnd] [smalldatetime] NULL ,
	[COBRAPaidThru] [smalldatetime] NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[OverageCoverageFlag] [tinyint] NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[DataChangeDate] [smalldatetime] NOT NULL ,
	[AuditLogonID] [int] NOT NULL 
	)


CREATE TABLE #TempAppDependentCoverageDistinct 
		(
		DependentCoveragesID int, 
		SaveOrder int
		)

/**********************************************
Insert the records into the Temp Table
**********************************************/
INSERT 	INTO #TempAppDependentCoverageDistinct
SELECT 	DependentCoveragesID, 
		MAX(SaveOrder)
FROM 	AppDependentCoverage
WHERE	eeApprovalFlagID = 1
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NOT NULL
GROUP 	BY 	DependentCoveragesID


INSERT 	INTO #TempAppDependentCoverageDistinct
SELECT 	DependentCoveragesID, 
		SaveOrder
FROM 	AppDependentCoverage
WHERE	eeApprovalFlagID = 1
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NULL
AND 	DependentCoveragesID NOT IN 
					(
					Select 	DependentCoveragesID
					FROM 	#TempAppDependentCoverageDistinct
					)
GROUP 	BY 	DependentCoveragesID,
		SaveOrder

INSERT	INTO #TempAppDependentCoverage
SELECT 	ADC.[AppDepRecordID],
		ADC.[DependentCoveragesID],
		ADC.[DependentsID],
		ADC.[PersonsCoverageID],
		ADC.[HasCOB],
		ADC.[CoverageBeginDate],
		ADC.[CoverageChangeDate],
		ADC.[CoverageEndDate],
		ADC.[COBRABegin],
		ADC.[COBRAEnd],
		ADC.[COBRAPaidThru],
		ADC.[eeElectionTypeID],
		ADC.[eeEventID],
		ADC.[EventDate],
		ADC.[PCPName1],
		ADC.[PCPName2],
		ADC.[OverageCoverageFlag],
		ADC.[EmployerKey],
		ADC.[eeApprovalFlagID],
		ADC.[ApprovedBy],
		ADC.[ApprovalDate],
		ADC.[RejectionReason],
		ADC.[ProofDocument],
		ADC.[ProofSubmissionDate],
		ADC.[SaveOrder],
		ADC.[AppPersonRecordID],
		ADC.[DataChangeDate],
		ADC.[AuditLogonID]
FROM 	AppDependentCoverage ADC
		INNER JOIN #TempAppDependentCoverageDistinct TADC
						ON 	ADC.DependentCoveragesID = TADC.DependentCoveragesID 
						AND ADC.SaveOrder = TADC.SaveOrder


/**********************************************************
Insert the records into the consolidated table
**********************************************************/
INSERT 	INTO ConsolidatedDepCoverage  
SELECT	* 
FROM	DependentCoverage 
WHERE	PersonsCoverageID IN 
				(
				SELECT	DISTINCT PersonsCoverageID 
				FROM	PersonCoverage 
				WHERE	Employersid = @EmployersID
				) 
AND		CoverageChangeDate <@temprundate



INSERT	INTO #TmpConsolidated1
SELECT	[DependentCoveragesID],
		[DependentsID],
		[PersonsCoverageID],
		[HasCOB],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABegin],
		[COBRAEnd],
		[COBRAPaidThru],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[OverageCoverageFlag],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID] 
FROM	#TempAppDependentCoverage 
WHERE	eeApprovalFlagID = 1 
AND		CoverageChangeDate < @temprundate 
AND		(
			(
			PersonsCoverageID IN
				(
				SELECT	DISTINCT PersonsCoverageID 
				FROM	PersonCoverage 
				WHERE	Employersid = @EmployersID
				)
			)  
			or 
			(
			PersonsCoverageID IN
				(
				SELECT 	DISTINCT PersonsCoverageID 
				FROM	AppPersonCoverage 
				WHERE	Employersid = @EmployersID
				)
			)
		)


DELETE
FROM	ConsolidatedDepCoverage 
WHERE	DependentCoveragesID IN
				(
				SELECT	DependentCoveragesID 
				FROM	#TmpConsolidated1
				)

/*
INSERT	INTO ConsolidatedDepCoverage 
		(
		DependentCoveragesID ,DependentsID ,PersonsCoverageID ,HasCOB ,CoverageBeginDate ,
		CoverageChangeDate ,CoverageEndDate ,COBRABegin ,COBRAEnd ,COBRAPaidThru ,
		eeElectionTypeID,eeEventID, EventDate ,PCPName1 ,PCPName2 ,EmployerKey ,
		updateNum ,DataChangeDate ,AuditLogonID
		)
SELECT	DependentCoveragesID,DependentsID ,PersonsCoverageID ,HasCOB ,CoverageBeginDate ,
		CoverageChangeDate ,CoverageEndDate ,COBRABegin ,COBRAEnd ,COBRAPaidThru ,
		eeElectionTypeID ,eeEventID,EventDate ,PCPName1 ,PCPName2 ,EmployerKey ,
		updateNum ,DataChangeDate ,AuditLogonID 
FROM	#TmpConsolidated1
*/

INSERT	INTO ConsolidatedDepCoverage 
SELECT	*
FROM	#TmpConsolidated1

--select * from ConsolidatedDepCoverage

DROP TABLE #TempAppDependentCoverage
DROP TABLE #TempAppDependentCoverageDistinct
DROP TABLE #TmpConsolidated1




GO

