   
if exists (select * from sysobjects where id = object_id(N'[dbo].[eMap_ConsolidateCoveragePERA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[eMap_ConsolidateCoveragePERA]
GO


CREATE PROCEDURE [dbo].[eMap_ConsolidateCoveragePERA] 
						(
							@RunDate 			smallDatetime, 
							@EmployersID 		int,
							@intIncludePending	int = 1
						) 
									
AS

 
/***************************************************************************************************************
Name:  		eMap_ConsolidateCoveragePERA 

Created By: Christopher Richards
Date:  		5/7/01
 
Purpose: 	This will consolidate the PersonCoverage and AppPersonCoverage into one 
			table ConsolidatedPerCoverage.  It will take approved coverage records
			that have not been syncronized, 
 
Input Vars:	@RunDate 		Date 	The CutOff Date that you don't want coverage records begin dates after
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
			
02/03/2005	Thuy Bui
			Customized for PERA P01. Data will be gather according to the following order:
			1) Pull data in PersonCoverage table where ProductStartDate = 1st of the current month.
			2) Pull data from AppPersonCoverage table with approval flag = pending payment and there is no existing
				active coverage (i.e. in PersonCoverage table). All products have to be terminated.
			3) Pull data from PendingPersCoverage table.
			4) Pull data from RejectedAppPersonCoverage table. Top record only.
			5) Pull data from RejectedPendingPersCoverage table. Top record only.
02/16/2005	Record Consolidation
			Active is defined as an effective, non-terminated, non opt-out option.
			1.	Pull all coverage records from PersonCoverage for product id 14 (Plan 1) where ProductStartDate = 1st of 
				the month and where there are no active PersonCoverage records for product id 92-97
			2.	Pull all coverage records from AppPersonCoverage for product id 14 (Plan 1) where there are no active 
				PersonCoverage records for product id 14, 92-97
			3.	Pull all coverage records from PendingPersCoverage for product id 14 (Plan 1) where there are no active 
				PersonCoverage records or AppPersonCoverage records for product id 14, 92-97
			4.	Pull all RejectedAppPersonCoverage records for product id 14 (Plan 1) where reject reason is not equal to 
				Carlis’ system reject code and there are no PendingPersCoverage records or AppPersonCoverage records or 
				active PersonCoverage records for product id 14, 92-97
			5.	Pull all RejectedPendingPersCoverage records for product id 14 (Plan 1) where there are no 
				AppPersonCoverage records or active PersonCoverage records for product id 14, 92-97 or PendingPersCoverage 
				records for product id 14 
			6.	Pull all coverage records for product id 14, 92-97 where eeEventID = 36 (Termination) or 37 (Death) where 
				option id is not equal to 99
			7.	Pull all coverage records for product id 14, 92-97 where all products are opt-out and CoverageBeginDate 
				on any product is greater than 4/1/2005 and CoverageBeginDate is not equal to ProductStartDate
				
10/17/2005	TD#290 - Removed "ProductStartDate = 1st of the month" Restriction on Record Consolidation #1 
			1.	Pull all coverage records from PersonCoverage for product id 14 (Plan 1) 
				where there are no active PersonCoverage records for product id 92-97
				
04/11/2008	TD#922 - Corrected code for DateCode 4 that was assigning a value of 3 instead.
***************************************************************************************************************/
 

SET NOCOUNT ON
 

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@sdtTempRundate 		smalldatetime

DECLARE	@intApp1Flag		int
DECLARE	@intApp2Flag		int

DECLARE @intBaseTranCount		int

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

/*
	DECLARE	@RunDate 			smallDatetime
	DECLARE	@EmployersID 		int
	DECLARE	@intIncludePending	int
 
	SET		@RunDate 			= 	CONVERT(varchar, GETDATE(), 101)
	SET		@EmployersID		= 	xxx
	SET		@intIncludePending	= 	1
*/

Set @sdtTempRundate = DateAdd(d, 1, @Rundate)

SET	@intApp1Flag = 1
SET	@intApp2Flag = 1

--See if we should include pending Records
IF	@intIncludePending = 1
	SET	@intApp2Flag = 3


/**********************************************************************************************	
		Start the Transaction
**********************************************************************************************/
-- BEGIN TRANSACTION 


/**********************************************
		Clear the Table
**********************************************/
DELETE 
FROM 	ConsolidatedPerCoveragePERA
WHERE	EmployersID = @EmployersID

 
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/**********************************************
		Create temp table to hold "Active is defined 
		as an effective, non-terminated, non opt-out option."
**********************************************/
create table #TmpPersonID
      (PersonsID	int)
      
      
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/**********************************************
		Create temp table to hold consolidate PersonCoverage data
**********************************************/
CREATE	TABLE #TmpConsolidated
		(
		[PersonsCoverageID] 		[int] NOT NULL ,
		[PersonsID] 				[int] NOT NULL ,
		[ProductsID] 				[int] NOT NULL ,
		[OptionsID] 				[int] NOT NULL ,
		[EmployersID] 				[int] NOT NULL ,
		[eeCoverageLevelsID] 		[int] NULL ,
		[CoverageBeginDate] 		[smalldatetime] NOT NULL ,
		[CoverageChangeDate] 		[smalldatetime] NOT NULL ,
		[CoverageEndDate] 			[smalldatetime] NULL ,
		[TerminationAssignmentDate] [smalldatetime] NULL ,
		[ProductStartDate] 			[smalldatetime] NULL ,
		[CarrierStartDate] 			[smalldatetime] NULL ,
		[CarrierTerminationDate] 	[smalldatetime] NULL ,
		[ProdOptCovTerminationDate] [smalldatetime] NULL ,
		[CoverageCostChangeDate] 	[smalldatetime] NULL ,
		[PseudoSSN] 				[varchar] (15) NULL ,
		[eeElectionTypeID] 			[int] NOT NULL ,
		[eeEventID] 				[int] NOT NULL ,
		[EventDate] 				[smalldatetime] NOT NULL ,
		[PCPName1] 					[varchar] (100) NULL ,
		[PCPName2] 					[varchar] (100) NULL ,
		[EstPCP1Patient] 			[tinyint] NOT NULL ,
		[EstPCP2Patient] 			[tinyint] NOT NULL ,
		[AssignmentDate] 			[smalldatetime] NOT NULL ,
		[PayPeriodCostPre] 			[decimal] (18,2) NOT NULL ,
		[PayPeriodCostPost] 		[decimal] (18,2) NOT NULL ,
		[GoalAmount] 				[decimal] (18,2) NOT NULL ,
		[MonthlyCostPre] 			[decimal] (18,2) NOT NULL ,
		[MonthlyCostPost] 			[decimal] (18,2) NOT NULL ,
		[MonthlyPremium] 			[decimal] (18,2) NOT NULL ,
		[Volume] 					[decimal] (18,2) NOT NULL ,
		[EmployerKey] 				[varchar] (30) NULL ,
		[Rate] 						[decimal] (18,4) NOT NULL ,
		[RatePer] 					[decimal] (18,2) NOT NULL ,
		[TaxFlag] 					[tinyint] NOT NULL ,
		[BillingCode] 				[varchar] (50) NULL ,
		[ReasonID] 					[int] NULL ,
		[ReasonText] 				[varchar] (256) NULL ,
		[PriorCoverageMonth] 		[int] NULL ,
		[DateCode] 					[tinyint] NOT NULL ,
		[DataChangeDate] 			[smalldatetime] NOT NULL ,
		[AuditLogonID] 				[int] NOT NULL 
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/**************************************************
		6.	Pull all pending coverage records for product id 14, 92-97 where 
			eeEventID = 36 (Termination)
			option id is not equal to 99
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		3 ,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	AppPersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	(
											PROD.[EmployerKey]	=	'14'	OR
											CAST(PROD.[EmployerKey]	AS int) BETWEEN	92 AND 97
										)
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[eeEventID] = 36
AND		PC.[eeApprovalFlagID] <= @intApp2Flag
AND 	PC.[CoverageChangeDate] < @sdtTempRundate
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 31

		GOTO ERRORHANDLER
	END


/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 32

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 33

		GOTO ERRORHANDLER
	END


/**************************************************
		6.	Pull all pending coverage records for product id 14, 92-97 where 
			eeEventID = 37 (Death)
			option id is not equal to 99
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		4 ,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	AppPersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	(
											PROD.[EmployerKey]	=	'14'	OR
											CAST(PROD.[EmployerKey]	AS int) BETWEEN	92 AND 97
										)
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[eeEventID] = 37
AND		PC.[eeApprovalFlagID] <= @intApp2Flag
AND 	PC.[CoverageChangeDate] < @sdtTempRundate
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 34

		GOTO ERRORHANDLER
	END


/**************************************************
		6.	Pull all coverage records for product id 14, 92-97 where 
			eeEventID = 36 (Termination) or 37 (Death) where 
			option id is not equal to 99
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 35

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 36

		GOTO ERRORHANDLER
	END


INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		3 ,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	PersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	(
											PROD.[EmployerKey]	=	'14'	OR
											CAST(PROD.[EmployerKey]	AS int) BETWEEN	92 AND 97
										)
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[eeEventID] = 36
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/**************************************************
		6.	Pull all coverage records for product id 14, 92-97 where 
			eeEventID = 36 (Termination) or 37 (Death) where 
			option id is not equal to 99
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/**************************************************
		6.	Pull all coverage records for product id 14, 92-97 where 
			eeEventID = 36 (Termination) or 37 (Death) where 
			option id is not equal to 99
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		4 ,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	PersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	(
											PROD.[EmployerKey]	=	'14'	OR
											CAST(PROD.[EmployerKey]	AS int) BETWEEN	92 AND 97
										)
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[eeEventID] = 37
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/**************************************************
		1.	Pull all coverage records from PersonCoverage for product id 14 (Plan 1) 
			where ProductStartDate = 1st of the month and where there are no active 
			PersonCoverage records for product id 92-97
		These people are not on #TmpPersonID
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table
		These are people with active coverage for product 92 - 97
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		PC.[PersonsID]
FROM	PersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	CAST(PROD.[EmployerKey]	AS int) BETWEEN	92 AND 97
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = @EmployersID
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


/**************************************************
		1.	Pull all coverage records from PersonCoverage for product id 14 (Plan 1) 
			where ProductStartDate = 1st of the month and where there are no active 
			PersonCoverage records for product id 92-97
		These people are not on #TmpPersonID
		
		Per TD #290 - Removed restriction on ProductStartDate
**************************************************/
DECLARE	@cFirstOfMonthDate	AS char(10)

SET		@cFirstOfMonthDate 	= 	RIGHT('0' + CAST(Month(GETDATE()) AS varchar), 2) +
								'/01/' +
								CAST(Year(GETDATE()) AS varchar)

INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		2,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	PersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] 	= 	@EmployersID
--AND		CONVERT(char(10), PC.[ProductStartDate], 101)	=	@cFirstOfMonthDate
AND		t.[PersonsID]		IS	NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/**************************************************
		2.	Pull all coverage records from AppPersonCoverage for 
			product id 14 (Plan 1) where there are no active 
			PersonCoverage records for product id 14, 92-97
		These people are not already on #TmpConsolidated
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
		People that are currently on #TmpConsolidated
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END


/**************************************************
		2.	Pull all coverage records from AppPersonCoverage for 
			product id 14 (Plan 1) where there are no active 
			PersonCoverage records for product id 14, 92-97
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		1,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	AppPersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[eeApprovalFlagID] <= @intApp2Flag
AND 	PC.[CoverageChangeDate] < @sdtTempRundate
AND 	PC.[SaveOrder] IS NOT NULL
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		1,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	AppPersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
		LEFT JOIN #TmpConsolidated AS tC	ON	tC.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[eeApprovalFlagID] <= @intApp2Flag
AND 	PC.[CoverageChangeDate] < @sdtTempRundate
AND 	PC.[SaveOrder] IS NULL
AND		(
			t.[PersonsID] IS NULL	OR
			tC.[PersonsID] IS NULL
		)
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 15

		GOTO ERRORHANDLER
	END


/**************************************************
		3.	Pull all coverage records from PendingPersCoverage 
			for product id 14 (Plan 1) where there are no active 
			PersonCoverage records or AppPersonCoverage records 
			for product id 14, 92-97
		These people are not already on #TmpConsolidated
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 16

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 17

		GOTO ERRORHANDLER
	END


/**************************************************
		3.	Pull all coverage records from PendingPersCoverage 
			for product id 14 (Plan 1) where there are no active 
			PersonCoverage records or AppPersonCoverage records 
			for product id 14, 92-97
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		1,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	PendingPersCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 18

		GOTO ERRORHANDLER
	END


/**************************************************
		4.	Pull all RejectedAppPersonCoverage records for product 
			id 14 (Plan 1) where reject reason is not equal to 
			Carlis’ system reject code and there are no PendingPersCoverage 
			records or AppPersonCoverage records or active PersonCoverage 
			records for product id 14, 92-97
		These people are not already on #TmpConsolidated
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 19

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 20

		GOTO ERRORHANDLER
	END


/**************************************************
		4.	Pull all RejectedAppPersonCoverage records for product 
			id 14 (Plan 1) where reject reason is not equal to 
			Carlis’ system reject code and there are no PendingPersCoverage 
			records or AppPersonCoverage records or active PersonCoverage 
			records for product id 14, 92-97
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		5,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	RejectedAppPersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[RejectionReason] != 'Premium Payment - A later record found'
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 21

		GOTO ERRORHANDLER
	END


/**************************************************
		5.	Pull all RejectedPendingPersCoverage records for product id 14 
			(Plan 1) where there are no AppPersonCoverage records or active 
			PersonCoverage records for product id 14, 92-97 or PendingPersCoverage 
			records for product id 14.
		These people are not already on #TmpConsolidated
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 22

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 23

		GOTO ERRORHANDLER
	END


/**************************************************
		5.	Pull all RejectedPendingPersCoverage records for product id 14 
			(Plan 1) where there are no AppPersonCoverage records or active 
			PersonCoverage records for product id 14, 92-97 or PendingPersCoverage 
			records for product id 14.
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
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
		5,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	RejectedPendingPersCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	0
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[RejectionReason] != 'Premium Payment - A later record found'
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 24

		GOTO ERRORHANDLER
	END


/**************************************************
		7.	Pull all coverage records for product id 14, 92-97 
			where all products are opt-out and CoverageBeginDate 
			on any product is greater than 4/1/2005 and 
			CoverageBeginDate is not equal to ProductStartDate
**************************************************/
/**************************************************
		Clean out data
**************************************************/
DELETE	
FROM	#TmpPersonID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 25

		GOTO ERRORHANDLER
	END


/**************************************************
		Insert the distinct PersonsID into the TmpPersonID Table 
**************************************************/
INSERT	INTO #TmpPersonID

SELECT	DISTINCT
		t.[PersonsID]
FROM	#TmpConsolidated AS t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 26

		GOTO ERRORHANDLER
	END


/**************************************************
		7.	Pull all coverage records for product id 14, 92-97 
			where all products are opt-out and CoverageBeginDate 
			on any product is greater than 4/1/2005 and 
			CoverageBeginDate is not equal to ProductStartDate
**************************************************/
INSERT 	INTO #TmpConsolidated

SELECT	PC.[PersonsCoverageID],
		PC.[PersonsID],
		PC.[ProductsID],
		PC.[OptionsID],
		PC.[EmployersID],
		PC.[eeCoverageLevelsID],
		PC.[CoverageBeginDate],
		PC.[CoverageChangeDate],
		ISNULL(PC.[CoverageEndDate], DATEADD(dd, -1, PC.[CoverageBeginDate])),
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
		3 ,	-- [DateCode]
		PC.[DataChangeDate],
		PC.[AuditLogonID]
FROM	PersonCoverage AS PC
		INNER JOIN Products AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
									AND	PROD.[ProductsID]	=	PC.[ProductsID]
									AND	(
											PROD.[EmployerKey]	=	'14'	OR
											CAST(PROD.[EmployerKey]	AS int) BETWEEN	92 AND 97
										)
		INNER JOIN Options AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
									AND	OPT.[ProductsID]	=	PC.[ProductsID]
									AND	OPT.[OptionsID]		=	PC.[OptionsID]
									AND	OPT.[OptOutFlag]	=	1
		LEFT JOIN #TmpPersonID AS t	ON	t.[PersonsID]		=	PC.[PersonsID]
WHERE	PC.[EmployersID] = 	@EmployersID
AND		PC.[CoverageBeginDate] > '04/01/2005'
AND		PC.[CoverageBeginDate] != PC.[ProductStartDate]
AND		t.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 27

		GOTO ERRORHANDLER
	END


INSERT 	INTO ConsolidatedPerCoveragePERA 

SELECT	[PersonsCoverageID], 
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
		[DateCode],
		[DataChangeDate], 
		[AuditLogonID]
FROM	#TmpConsolidated


IF @@ERROR != 0 
	BEGIN
		SET @intError = 28

		GOTO ERRORHANDLER
	END


DROP TABLE #TmpPersonID
DROP TABLE #TmpConsolidated


IF @@ERROR != 0 
	BEGIN
		SET @intError = 29

		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Commit the Transaction
**********************************************************************************************/
-- COMMIT TRANSACTION


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
			ROLL BACK the Transaction
	**********************************************************************************************/
	/*
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
	*/
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Clear the Table ConsolidatedPerCoveragePERA.'
			WHEN 2 THEN 'Error There was a Problem Create temp table TmpPersonID.'
			WHEN 3 THEN 'Error There was a Problem Create temp table TmpConsolidated.'
			WHEN 4 THEN 'Error There was a Problem Inserting data into TmpConsolidated for Termination.'
			WHEN 5 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 6 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 7 THEN 'Error There was a Problem Inserting data into TmpConsolidated for Death.'
			WHEN 8 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 9 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 10 THEN 'Error There was a Problem Insert people with active coverage for product 92 - 97.'
			WHEN 11 THEN 'Error There was a Problem Insert people with ProductStartDate = 1st of the month and where there are no active.'
			WHEN 12 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 13 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 14 THEN 'Error There was a Problem Insert all coverage records from AppPersonCoverage for Save Order is not null.'
			WHEN 15 THEN 'Error There was a Problem Insert all coverage records from AppPersonCoverage for Save Order is null.'
			WHEN 16 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 17 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 18 THEN 'Error There was a Problem Insert all coverage records from PendingPersCoverage.'
			WHEN 19 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 20 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 21 THEN 'Error There was a Problem Insert all coverage records from Rejected 1.'
			WHEN 22 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 23 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 24 THEN 'Error There was a Problem Insert all coverage records from Rejected 2.'
			WHEN 25 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 26 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 27 THEN 'Error There was a Problem Insert all coverage records for coverage begin date greater than 4/1/2005 and.'
			WHEN 29 THEN 'Error There was a Problem Insert data into ConsolidatedPerCoveragePERA.'
			WHEN 30 THEN 'Error There was a Problem Dropping tables.'
			WHEN 31 THEN 'Error There was a Problem Insert pending coverage records (Termination).'
			WHEN 32 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 33 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
			WHEN 34 THEN 'Error There was a Problem Insert pending coverage records (Death).'
			WHEN 35 THEN 'Error There was a Problem Clear the Table TmpPersonID.'
			WHEN 36 THEN 'Error There was a Problem Insert the distinct PersonsID into the TmpPersonID Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO
