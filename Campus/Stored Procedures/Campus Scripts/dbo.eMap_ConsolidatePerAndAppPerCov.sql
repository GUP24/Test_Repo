   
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
DELETE 
FROM 	ConsolidatedPerCoverage

 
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
		[DataChangeDate] [smalldatetime] NOT NULL ,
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
		AP.[eeCoverageLevelsID],
		AP.[CoverageBeginDate],
		AP.[CoverageChangeDate],
		AP.[CoverageEndDate],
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
		AP.[PayPeriodCostPre],
		AP.[PayPeriodCostPost],
		AP.[GoalAmount],
		AP.[MonthlyCostPre],
		AP.[MonthlyCostPost],
		AP.[MonthlyPremium],
		AP.[Volume],
		AP.[EmployerKey],
		AP.[Rate],
		AP.[TaxFlag],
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


DROP TABLE #TempAppPersonCoverageDistinct
DROP TABLE #TmpConsolidated


GO


