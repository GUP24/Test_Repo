   
if exists (select * from sysobjects where id = object_id(N'[dbo].[eMap_ConsolidatePerAndAppPerCov]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[eMap_ConsolidatePerAndAppPerCov]
GO


CREATE PROCEDURE [dbo].[eMap_ConsolidatePerAndAppPerCov]
						(
							@RunDate 			smallDatetime, 
							@EmployersID 		int,
							@intJobsID			int,
							@intIncludePending	int = 0,
							@iIncludeTermProd	int = 0
						) 
									
AS

 
/***************************************************************************************************************
Name:  		eMap_ConsolidatePerAndAppPerCov 

Created By: Christopher Richards
Date:  		5/7/01
 
Purpose: 	This will consolidate the PersonCoverage and AppPersonCoverage into one 
			table ConsolidatedPerCoverage.  It will take approved coverage records
			that have not been syncronized, 
 
Input Vars:
			@RunDate 	Date 	The CutOff Date that you don't want coverage records begin dates after
			@EmployersID 	Int 	EmployersID
 		
History:
11/7/2001	Christopher Richards	
			Added Second Insert into TempDistinct Table to accomidate if NULL
			Save Orders are in the Group
			--It will take records with a save order over ones without.
			Added Goal Amount to be added from the App Table
					
5/10/2002	Christopher Richards	
			Changed the SP to work with the 4.0 Database and 4.0 Consolidated Tables
					
03/25/2003	Hung Bui
			Made the SP and the Tables Campus 5.0 Compliant
			
4/14/2003	Christopher Richards
			Modified float datatype to Decimal

5/21/2004	Nathan Johnson
			Changed "INSERT INTO ConsolidatedPerCoverage SELECT * FROM PersonCoverage"
			to explicitly list the columns from 5.0 PersonCoverage (for 5.5).
02/04/2005	Thuy Bui				Only pull data for the EmployersID passed in

03/17/2005	Nathan Johnson	
			Added 'mapJobsID' parameter, for inserting into the Consolidated Table.
			Changed the 'delete' statement to only delete for the current Job.

06/09/2005	Thuy Bui				6.6

06/14/2005	Thuy Bui				add SELECT DISTINCT to the query 

06/16/2005	Thuy Bui				When we do a BAFF pull from production, can we limit it to only active products?
***************************************************************************************************************/
 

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


--See if we should include pending Records
IF	@intIncludePending = 1
	SET	@intApp2Flag = 2


/**********************************************
Clear the Table
**********************************************/
DELETE 
FROM 	ConsolidatedPerCoverage
WHERE	mapJobsID = @intJobsID

 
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
		[Credits] [decimal] (18, 4) NULL,
		[OriginalVolume] [decimal] (18, 4) NULL,
		[VolumeAge] [int] NULL,
		[PaidThroughDate] [smalldatetime] NULL
		)


/**************************************************
Create the Table to hold the Latest RecordID
**************************************************/
CREATE TABLE #TempAppPersonCoverageDistinct 
		(
		PersonsCoverageID int, 
		SaveOrder int
		)


-- Include terminated products
IF @iIncludeTermProd = 1
	BEGIN
		-- Insert the Records in to the Temp Table 
		INSERT 	INTO #TempAppPersonCoverageDistinct

		-- SaveOrder IS NOT NULL
		SELECT  DISTINCT
				PersonsCoverageID, 
				MAX(SaveOrder)
		FROM   	AppPersonCoverage
		WHERE	EmployersID = @EmployersID
		AND		eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
		AND 	CoverageChangeDate < @temprundate
		AND 	SaveOrder IS NOT NULL
		GROUP BY 
				PersonsCoverageID


		-- SaveOrder IS NULL
		INSERT 	INTO #TempAppPersonCoverageDistinct

		SELECT  DISTINCT
				PersonsCoverageID, 
				SaveOrder
		FROM   	AppPersonCoverage
		WHERE	EmployersID = @EmployersID
		AND		eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
		AND 	CoverageChangeDate < @temprundate
		AND 	SaveOrder IS NULL
		AND 	PersonsCoverageID NOT IN 
				(
					Select 	PersonsCoverageID
					FROM 	#TempAppPersonCoverageDistinct
				)
		GROUP BY 
				PersonsCoverageID,
				SaveOrder
	END
-- Do Not include terminated products
ELSE
	BEGIN
		-- Insert the Records in to the Temp Table 
		INSERT 	INTO #TempAppPersonCoverageDistinct

		-- SaveOrder IS NOT NULL
		SELECT  DISTINCT
				APC.[PersonsCoverageID], 
				MAX(APC.[SaveOrder])
		FROM   	AppPersonCoverage AS APC
				INNER JOIN Products AS PROD	ON	PROD.[EmployersID]				= 	APC.[EmployersID]
											AND	PROD.[ProductsID]				=	APC.[ProductsID]
											AND	PROD.[ProductTerminationDate]	IS	NULL
		WHERE	APC.EmployersID = @EmployersID
		AND		APC.eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
		AND 	APC.CoverageChangeDate < @temprundate
		AND 	APC.SaveOrder IS NOT NULL
		GROUP BY 
				APC.PersonsCoverageID


		-- SaveOrder IS NULL
		INSERT 	INTO #TempAppPersonCoverageDistinct

		SELECT  DISTINCT
				APC.[PersonsCoverageID], 
				MAX(APC.[SaveOrder])
		FROM   	AppPersonCoverage AS APC
				INNER JOIN Products AS PROD	ON	PROD.[EmployersID]				= 	APC.[EmployersID]
											AND	PROD.[ProductsID]				=	APC.[ProductsID]
											AND	PROD.[ProductTerminationDate]	IS	NULL
		WHERE	APC.EmployersID = @EmployersID
		AND		APC.eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
		AND 	APC.CoverageChangeDate < @temprundate
		AND 	APC.SaveOrder IS NULL
		AND 	APC.PersonsCoverageID NOT IN 
				(
					Select 	PersonsCoverageID
					FROM 	#TempAppPersonCoverageDistinct
				)
		GROUP BY 
				APC.PersonsCoverageID,
				APC.SaveOrder
	END


/***************************************************
Get the Consoldated records into the Temp Table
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
		[Credits],
		[OriginalVolume],
		[VolumeAge],
		[PaidThroughDate]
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
		AP.[Credits],
		AP.[OriginalVolume],
		AP.[VolumeAge],
		AP.[PaidThroughDate]
FROM   	AppPersonCoverage AP
		INNER JOIN #TempAppPersonCoverageDistinct TCD	ON 	AP.PersonsCoverageID 	= 	TCD.PersonsCoverageID 
														AND AP.SaveOrder 			= 	TCD.SaveOrder
WHERE  	AP.EmployersID = @EmployersID 
AND		AP.eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	AP.CoverageChangeDate < @temprundate
 

/*****************************************************
Insert the recrods into the Consolidated Table
*****************************************************/
-- Include terminated products
IF @iIncludeTermProd = 1
	BEGIN
		INSERT 	INTO ConsolidatedPerCoverage  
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
				[Credits],
				[OriginalVolume],
				[VolumeAge],
				[PaidThroughDate]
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
				[Credits],
				[OriginalVolume],
				[VolumeAge],
				[PaidThroughDate]
		FROM 	PersonCoverage 
		WHERE 	EmployersID = @EmployersID 
		AND 	CoverageChangeDate < @temprundate 
	END
-- DO NOT Include terminated products
ELSE
	BEGIN
		INSERT 	INTO ConsolidatedPerCoverage  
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
				[Credits],
				[OriginalVolume],
				[VolumeAge],
				[PaidThroughDate]
				)
		SELECT  DISTINCT
				@intJobsID,
				PC.[PersonsCoverageID], 
				PC.[PersonsID], 
				PC.[ProductsID], 
				PC.[OptionsID], 
				PC.[EmployersID], 
				PC.[eeCoverageLevelsID], 
				PC.[CoverageBeginDate], 
				PC.[CoverageChangeDate], 
				PC.[CoverageEndDate], 
				PC.[TerminationAssignmentDate], 
				PC.[ProductStartDate], 
				PC.[CarrierStartDate], 
				PC.[CarrierTerminationDate], 
				PC.[ProdOptCovTerminationDate], 
				PC.[CoverageCostChangeDate], 
				PC.[PseudoSSN], 
				PC.[eeElectionTypeID], 
				PC.[eeEventID], 
				PC.[EventDate], 
				PC.[PCPName1], 
				PC.[PCPName2], 
				PC.[EstPCP1Patient], 
				PC.[EstPCP2Patient], 
				PC.[AssignmentDate], 
				PC.[PayPeriodCostPre], 
				PC.[PayPeriodCostPost], 
				PC.[GoalAmount], 
				PC.[MonthlyCostPre], 
				PC.[MonthlyCostPost], 
				PC.[MonthlyPremium], 
				PC.[Volume], 
				PC.[EmployerKey], 
				PC.[Rate], 
				PC.[RatePer], 
				PC.[TaxFlag], 
				PC.[BillingCode], 
				PC.[ReasonID], 
				PC.[ReasonText], 
				PC.[PriorCoverageMonth], 
				PC.[DataChangeDate], 
				PC.[AuditLogonID],
				PC.[Credits],
				PC.[OriginalVolume],
				PC.[VolumeAge],
				PC.[PaidThroughDate]
		FROM 	PersonCoverage AS PC
				INNER JOIN Products AS PROD	ON	PROD.[EmployersID]				=	PC.[EmployersID]
											AND	PROD.[ProductsID]				=	PC.[ProductsID]
											AND	PROD.[ProductTerminationDate]	IS 	NULL
		WHERE 	PC.EmployersID = @EmployersID 
		AND 	PC.CoverageChangeDate < @temprundate 
	END
 
 
DELETE 	CPC
FROM 	ConsolidatedPerCoverage AS CPC
		INNER JOIN #TmpConsolidated AS t 	ON	t.[EmployersID]			=	CPC.[EmployersID]
											AND t.[PersonsCoverageID]	=	CPC.[PersonsCoverageID]
WHERE	CPC.[EmployersID] = @EmployersID
 

INSERT 	INTO ConsolidatedPerCoverage 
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
		[Credits],
		[OriginalVolume],
		[VolumeAge],
		[PaidThroughDate]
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
		[Credits],
		[OriginalVolume],
		[VolumeAge],
		[PaidThroughDate]
FROM	#TmpConsolidated


DROP TABLE #TempAppPersonCoverageDistinct
DROP TABLE #TmpConsolidated


GO
