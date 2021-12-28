  
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_SOM_H01_Consolidate_Coverages]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_SOM_H01_Consolidate_Coverages]
GO




CREATE PROCEDURE [dbo].[sp_br_SOM_H01_Consolidate_Coverages]
						(
							@intJobsID			int,
							@RunDate 			smallDatetime
						) 
									
AS


/******************************************************************
Purpose :	This will consolidate the PersonCoverage and AppPersonCoverage (and possibly PendingPersCoverage) into one 
			table ConsolidatedPerCoverage for the SOM H01 load and LOA Process

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		05/08/2007	TD #1600 (BAEDI) and ITG #53925

History:	
			
Notes:		

Sample:


	DECLARE @intJobsID				int

	
	SET 	@intJobsID 			= xxx

	EXEC sp_br_SOM_H01_Consolidate_Coverages		@intJobsID
*******************************************************************/
 


SET NOCOUNT ON
 

DECLARE	@TempRundate 		smalldatetime
DECLARE @PersonsCoverageID 	int

DECLARE	@intApp1Flag		int
DECLARE	@intApp2Flag		int

/*
	DECLARE	@RunDate 			smallDatetime
	DECLARE	@EmployersID 		int
	DECLARE	@intJobsID			int
	DECLARE	@intIncludePending	int
	DECLARE	@iIncludeTermProd	int
	
	SET		@RunDate 			= 'mm/dd/ccyy'
	SET		@EmployersID		= xxx
	SET		@intJobsID			= xxx
	SET		@intIncludePending	= 0
	SET		@iIncludeTermProd	= 0
*/

Set @TempRunDate = DateAdd(d, 1, @Rundate)
SET	@intApp1Flag = 1
SET	@intApp2Flag = 1


SET	@intApp2Flag = 2


/**********************************************
Clear the Table
**********************************************/
DELETE 
FROM 	ConsolidatedPerCoverageCampus

 
CREATE	TABLE #TmpConsolidated
		(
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
		[DataChangeDate] [smalldatetime] NOT NULL ,
		[AuditLogonID] [int] NOT NULL ,
		[SourceTable] [varchar] (10) NULL 
		)


/**************************************************
Create the Table to hold the Latest RecordID for Pending
**************************************************/
CREATE TABLE #TempPendingPersCoverageDistinct 
		(
		PersonsCoverageID int, 
		PendingPersRecordID int
		)

/**************************************************
Load Pending 
**************************************************/
INSERT INTO #TempPendingPersCoverageDistinct (PendingPersRecordID, PersonsCoverageID)
SELECT 	DISTINCT 
		max(PendingPersRecordID),
		PersonsCoverageID
FROM	PendingPersCoverageCampus
WHERE	mapJobsID = @intJobsID
AND		CoverageChangeDate < @temprundate
GROUP BY 
	PersonsCoverageID



/**************************************************

Create the Table to hold the Latest RecordID
**************************************************/
CREATE TABLE #TempAppPersonCoverageDistinct 
		(
		PersonsCoverageID int, 
		SaveOrder int
		)

-- Insert the App person coverage Records in to the Temp Table which have a save order
INSERT 	INTO #TempAppPersonCoverageDistinct
SELECT  DISTINCT
		PersonsCoverageID, 
		MAX(SaveOrder)
FROM   	AppPersonCoverageCampus
WHERE	mapJobsID = @intJobsID
AND		eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NOT NULL
AND 	PersonsCoverageID NOT IN 
		(
			Select 	PersonsCoverageID
			FROM 	#TempPendingPersCoverageDistinct
		)
GROUP BY 
		PersonsCoverageID
		
-- Insert the App person coverage Records in to the Temp Table which do not have a save order
INSERT 	INTO #TempAppPersonCoverageDistinct		
SELECT  DISTINCT
		PersonsCoverageID, 
		SaveOrder
FROM   	AppPersonCoverageCampus
WHERE	mapJobsID = @intJobsID
AND		eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NULL
AND 	PersonsCoverageID NOT IN 
		(
			Select 	PersonsCoverageID
			FROM 	#TempAppPersonCoverageDistinct
		)
AND 	PersonsCoverageID NOT IN 
		(
			Select 	PersonsCoverageID
			FROM 	#TempPendingPersCoverageDistinct
		)
GROUP BY 
		PersonsCoverageID,
		SaveOrder
				

/**************************************************
Create the Table to hold the Latest RecordID for PersonCoverage
**************************************************/
CREATE TABLE #TempPersonCoverageDistinct 
		(
		PersonsCoverageID int
		)
		
-- Insert the App person coverage Records in to the Temp Table which do not have a save order
INSERT 	INTO #TempPersonCoverageDistinct		
SELECT  DISTINCT
		PersonsCoverageID
FROM   	PersonCoverageCampus
WHERE	mapJobsID = @intJobsID
AND 	PersonsCoverageID NOT IN 
		(
			Select 	PersonsCoverageID
			FROM 	#TempAppPersonCoverageDistinct
		)
AND 	PersonsCoverageID NOT IN 
		(
			Select 	PersonsCoverageID
			FROM 	#TempPendingPersCoverageDistinct
		)		


/***************************************************
Get the Consoldated records from Pending into the Temp Table
***************************************************/
INSERT 	INTO #TmpConsolidated
		(
		[PersonsCoverageID],
		[PersonsID],
		[ProductsID],
		[OptionsID],
		[EmployersID],
		[eeCoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[GoalAmount],
		[MonthlyCostPre],
		[MonthlyCostPost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[Rate],
		[RatePer],
		[TaxFlag],
		[BillingCode],
		[ReasonID],
		[ReasonText],
		[PriorCoverageMonth],
		[DataChangeDate],
		[AuditLogonID],
		[SourceTable]
		)

SELECT  DISTINCT
		AP.[PersonsCoverageID],
		AP.[PersonsID],
		AP.[ProductsID],
		AP.[OptionsID],
		AP.[EmployersID],
		AP.[eeCoverageLevelsID],
		AP.[CoverageBeginDate],
		AP.[CoverageChangeDate],
		AP.[CoverageEndDate],
		AP.[TerminationAssignmentDate],
		AP.[ProductStartDate],
		AP.[CarrierStartDate],
		AP.[CarrierTerminationDate],
		AP.[ProdOptCovTerminationDate],
		AP.[CoverageCostChangeDate],
		AP.[PseudoSSN],
		AP.[eeElectionTypeID],
		AP.[eeEventID],
		AP.[EventDate],
		AP.[PCPName1],
		AP.[PCPName2],
		AP.[EstPCP1Patient],
		AP.[EstPCP2Patient],
		AP.[AssignmentDate],
		AP.[PayPeriodCostPre],
		AP.[PayPeriodCostPost],
		AP.[GoalAmount],
		AP.[MonthlyCostPre],
		AP.[MonthlyCostPost],
		AP.[MonthlyPremium],
		AP.[Volume],
		AP.[EmployerKey],
		AP.[Rate],
		AP.[RatePer],
		AP.[TaxFlag],
		AP.[BillingCode],
		AP.[ReasonID],
		AP.[ReasonText],
		AP.[PriorCoverageMonth],
		AP.[DataChangeDate],
		AP.[AuditLogonID],
		'PPC'
FROM   	PendingPersCoverageCampus AP
		INNER JOIN #TempPendingPersCoverageDistinct TCD	ON 	AP.PersonsCoverageID 	= 	TCD.PersonsCoverageID 
														AND AP.PendingPersRecordID 	= 	TCD.PendingPersRecordID
WHERE  	AP.mapJobsID = @intJobsID
AND		AP.eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	AP.CoverageChangeDate < @temprundate
 



/***************************************************
Get the Consoldated records from the App table into the Temp Table
***************************************************/
INSERT 	INTO #TmpConsolidated
		(
		[PersonsCoverageID],
		[PersonsID],
		[ProductsID],
		[OptionsID],
		[EmployersID],
		[eeCoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[PayPeriodCostPre],
		[PayPeriodCostPost],
		[GoalAmount],
		[MonthlyCostPre],
		[MonthlyCostPost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[Rate],
		[RatePer],
		[TaxFlag],
		[BillingCode],
		[ReasonID],
		[ReasonText],
		[PriorCoverageMonth],
		[DataChangeDate],
		[AuditLogonID],
		[SourceTable]
		)

SELECT  DISTINCT
		AP.[PersonsCoverageID],
		AP.[PersonsID],
		AP.[ProductsID],
		AP.[OptionsID],
		AP.[EmployersID],
		AP.[eeCoverageLevelsID],
		AP.[CoverageBeginDate],
		AP.[CoverageChangeDate],
		AP.[CoverageEndDate],
		AP.[TerminationAssignmentDate],
		AP.[ProductStartDate],
		AP.[CarrierStartDate],
		AP.[CarrierTerminationDate],
		AP.[ProdOptCovTerminationDate],
		AP.[CoverageCostChangeDate],
		AP.[PseudoSSN],
		AP.[eeElectionTypeID],
		AP.[eeEventID],
		AP.[EventDate],
		AP.[PCPName1],
		AP.[PCPName2],
		AP.[EstPCP1Patient],
		AP.[EstPCP2Patient],
		AP.[AssignmentDate],
		AP.[PayPeriodCostPre],
		AP.[PayPeriodCostPost],
		AP.[GoalAmount],
		AP.[MonthlyCostPre],
		AP.[MonthlyCostPost],
		AP.[MonthlyPremium],
		AP.[Volume],
		AP.[EmployerKey],
		AP.[Rate],
		AP.[RatePer],
		AP.[TaxFlag],
		AP.[BillingCode],
		AP.[ReasonID],
		AP.[ReasonText],
		AP.[PriorCoverageMonth],
		AP.[DataChangeDate],
		AP.[AuditLogonID],
		'APC'
FROM   	AppPersonCoverageCampus AP
		INNER JOIN #TempAppPersonCoverageDistinct TCD	ON 	AP.PersonsCoverageID 	= 	TCD.PersonsCoverageID 
														AND AP.SaveOrder 			= 	TCD.SaveOrder
WHERE  	AP.mapJobsID = @intJobsID
AND		AP.eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	AP.CoverageChangeDate < @temprundate
 

/*****************************************************
Insert the Person Coverage recrods into the Consolidated Table
*****************************************************/
INSERT 	INTO #TmpConsolidated  
		(

		[PersonsCoverageID], 
		[PersonsID], 
		[ProductsID], 
		[OptionsID], 
		[EmployersID], 
		[eeCoverageLevelsID], 
		[CoverageBeginDate], 
		[CoverageChangeDate], 
		[CoverageEndDate], 
		[TerminationAssignmentDate], 
		[ProductStartDate], 
		[CarrierStartDate], 
		[CarrierTerminationDate], 
		[ProdOptCovTerminationDate], 
		[CoverageCostChangeDate], 
		[PseudoSSN], 
		[eeElectionTypeID], 
		[eeEventID], 
		[EventDate], 
		[PCPName1], 
		[PCPName2], 
		[EstPCP1Patient], 
		[EstPCP2Patient], 
		[AssignmentDate], 
		[PayPeriodCostPre], 
		[PayPeriodCostPost], 
		[GoalAmount], 
		[MonthlyCostPre], 
		[MonthlyCostPost], 
		[MonthlyPremium], 
		[Volume], 
		[EmployerKey], 
		[Rate], 
		[RatePer], 
		[TaxFlag], 
		[BillingCode], 
		[ReasonID], 
		[ReasonText], 
		[PriorCoverageMonth], 
		[DataChangeDate], 
		[AuditLogonID],
		[SourceTable]
		)
SELECT  DISTINCT
		PC.[PersonsCoverageID], 
		[PersonsID], 
		[ProductsID], 
		[OptionsID], 
		[EmployersID], 
		[eeCoverageLevelsID], 
		[CoverageBeginDate], 
		[CoverageChangeDate], 
		[CoverageEndDate], 
		[TerminationAssignmentDate], 
		[ProductStartDate], 
		[CarrierStartDate], 
		[CarrierTerminationDate], 
		[ProdOptCovTerminationDate], 
		[CoverageCostChangeDate], 
		[PseudoSSN], 
		[eeElectionTypeID], 
		[eeEventID], 
		[EventDate], 
		[PCPName1], 
		[PCPName2], 
		[EstPCP1Patient], 
		[EstPCP2Patient], 
		[AssignmentDate], 
		[PayPeriodCostPre], 
		[PayPeriodCostPost], 
		[GoalAmount], 
		[MonthlyCostPre], 
		[MonthlyCostPost], 
		[MonthlyPremium], 
		[Volume], 
		[EmployerKey], 
		[Rate], 
		[RatePer], 
		[TaxFlag], 
		[BillingCode], 
		[ReasonID], 
		[ReasonText], 
		[PriorCoverageMonth], 
		[DataChangeDate], 
		[AuditLogonID],
		'PC'
FROM 	PersonCoverageCampus PC
		INNER JOIN #TempPersonCoverageDistinct t
			ON t.PersonsCoverageID = PC.PersonsCoverageID
WHERE 	PC.mapJobsID = @intJobsID




INSERT 	INTO ConsolidatedPerCoverageCampus 
		(
		[mapJobsID],
		[PersonsCoverageID], 
		[PersonsID], 
		[ProductsID], 
		[OptionsID], 
		[EmployersID], 
		[eeCoverageLevelsID], 
		[CoverageBeginDate], 
		[CoverageChangeDate], 
		[CoverageEndDate], 
		[TerminationAssignmentDate], 
		[ProductStartDate], 
		[CarrierStartDate], 
		[CarrierTerminationDate], 
		[ProdOptCovTerminationDate], 
		[CoverageCostChangeDate], 
		[PseudoSSN], 
		[eeElectionTypeID], 
		[eeEventID], 
		[EventDate], 
		[PCPName1], 
		[PCPName2], 
		[EstPCP1Patient], 
		[EstPCP2Patient], 
		[AssignmentDate], 
		[PayPeriodCostPre], 
		[PayPeriodCostPost], 
		[GoalAmount], 
		[MonthlyCostPre], 
		[MonthlyCostPost], 
		[MonthlyPremium], 
		[Volume], 
		[EmployerKey], 
		[Rate], 
		[RatePer], 
		[TaxFlag], 
		[BillingCode], 
		[ReasonID], 
		[ReasonText], 
		[PriorCoverageMonth], 
		[DataChangeDate], 
		[AuditLogonID],
		[SourceTable]
	
		)

SELECT  DISTINCT
		@intJobsID,
		[PersonsCoverageID], 
		[PersonsID], 
		[ProductsID], 
		[OptionsID], 
		[EmployersID], 
		[eeCoverageLevelsID], 
		[CoverageBeginDate], 
		[CoverageChangeDate], 
		[CoverageEndDate], 
		[TerminationAssignmentDate], 
		[ProductStartDate], 
		[CarrierStartDate], 
		[CarrierTerminationDate], 
		[ProdOptCovTerminationDate], 
		[CoverageCostChangeDate], 
		[PseudoSSN], 
		[eeElectionTypeID], 
		[eeEventID], 
		[EventDate], 
		[PCPName1], 
		[PCPName2], 
		[EstPCP1Patient], 
		[EstPCP2Patient], 
		[AssignmentDate], 
		[PayPeriodCostPre], 
		[PayPeriodCostPost], 
		[GoalAmount], 
		[MonthlyCostPre], 
		[MonthlyCostPost], 
		[MonthlyPremium], 
		[Volume], 
		[EmployerKey], 
		[Rate], 
		[RatePer], 
		[TaxFlag], 
		[BillingCode], 
		[ReasonID], 
		[ReasonText], 
		[PriorCoverageMonth], 
		[DataChangeDate], 
		[AuditLogonID],
		[SourceTable]
FROM	#TmpConsolidated


DROP TABLE #TempAppPersonCoverageDistinct
DROP TABLE #TempPendingPersCoverageDistinct
DROP TABLE #TempPersonCoverageDistinct
DROP TABLE #TmpConsolidated






GO
