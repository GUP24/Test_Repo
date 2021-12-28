CREATE PROCEDURE stage.sp_JobLogic_USANA_P01_Payroll
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary
			data feed from Campus to USANA Payroll

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins			10/28/2005		Created

History:	Richard W Collins			08/04/2006		Modified
			Converted to DP.NET
			
			Richard W Collins			11/07/2007		Modified 	TD #2588 (BAEDI) and ITG #67960
			Updated for 2008 Plan Year
			
			Gopala						02/01/2008		Modified	TD #2846
			Exclude fields 21,23,25,and 27 from the total per pay period amount (field 29) 
			when accumulating amounts. These are employer paid premiums. Also, modified formula 
			for field 23 Dependent Basic Life PPP amount to be Amount = MonthlyPremium * 12 / 26 + 009. 
			By adding + .009 the amounts on P01 match up more consistently with what is in Campus.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 64
SET		@intJobsID 			= 777
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_USANA_P01_Payroll]	@intEmployersID, 
												@intJobsID,
												@intLogLoadID,
												@intTestMode,
												@intAuditMode,
												@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 64
	SET		@intJobsID 			= 777
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_USANA_P01_Payroll'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	Update the PayPeriodCost for Medical + Dental
*************************************************************************/

UPDATE 	DO
SET	 	Med_Den_PPP = IsNULL(a.Med_Dent_Cost,0)
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN (
			select MapperID, 'Med_Dent_Cost' = sum(PC.PayPeriodCostPre) +  sum(PC.PayPeriodCostPost)
			FROM 	Persons50 AS P
					INNER JOIN PersonCoverage50 AS PC
								ON PC.[PersonsID] = P.[PersonsID]
					INNER JOIN camProducts AS PROD
								ON PROD.[ProductsID] = PC.[ProductsID]
			WHERE 		P.mapJobsID = @intJobsID
			AND			PROD.EmployerKey in ('1', '2')
			GROUP BY	MapperID
		) a
	on DO.MapperID = a.MapperID
WHERE 	DO.mapJobsID = @intJobsID


/*************************************************************************
	Update the PayPeriodCost and Goal Amount for HC FSA
*************************************************************************/

update 	DO
SET	HCA_PPP = IsNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
	HCA_Annual = IsNULL(PC.GoalAmount,0)
FROM	DataOutUsanaP01Payroll DO
JOIN 	Persons50 AS P
		ON DO.MapperID = P.MapperID
	INNER JOIN PersonCoverage50 AS PC
		ON PC.[PersonsID] = P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '19'



/*************************************************************************
	Update the PayPeriodCost for and Goal Amount DC FSA
*************************************************************************/
update 	DO
SET	DCA_PPP = IsNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
	DCA_Annual = IsNULL(PC.GoalAmount,0)
FROM	DataOutUsanaP01Payroll DO
JOIN 	Persons50 AS P
		ON DO.MapperID = P.MapperID
	INNER JOIN PersonCoverage50 AS PC
		ON PC.[PersonsID] = P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '20'



/*************************************************************************
	Update the PayPeriodCost for and Goal Amount Limited HSA FSA
*************************************************************************/
update 	DO
SET	Limited_HCA_PPP = IsNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
	Limited_HCA_Annual = IsNULL(PC.GoalAmount,0)
FROM	DataOutUsanaP01Payroll DO
JOIN 	Persons50 AS P
		ON DO.MapperID = P.MapperID
	INNER JOIN PersonCoverage50 AS PC
		ON PC.[PersonsID] = P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '21'



/*************************************************************************
	Update the PayPeriodCost for and Goal Amount HSA FSA
*************************************************************************/
update 	DO
SET	HSA_PPP = ISNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
	HSA_Annual = ISNULL(PC.GoalAmount,0)
FROM	DataOutUsanaP01Payroll DO
JOIN 	Persons50 AS P
		ON DO.MapperID = P.MapperID
	INNER JOIN PersonCoverage50 AS PC
		ON PC.[PersonsID] = P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '22'

/*************************************************************************
	TD #2588
	Update payperiodcost and volume for Vol EE Life
*************************************************************************/
UPDATE 	DO
SET		Vol_EE_Life_PPP_Amount 	= ISNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
		Vol_EE_Life_Benefit 	= ISNULL(PC.Volume,0)
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '14'

/*************************************************************************
	TD #2588
	Update payperiodcost and volume for Vol SP Life
*************************************************************************/
UPDATE 	DO
SET		Vol_Spouse_Life_PPP_Amount 	= ISNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
		Vol_Spouse_Life_Benefit 	= ISNULL(PC.Volume,0)
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '16'

/*************************************************************************
	TD #2588
	Update payperiodcost and volume for Vol CH Life
*************************************************************************/
UPDATE 	DO
SET		Vol_Child_Life_PPP_Amount 	= ISNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
		Vol_Child_Life_Benefit 		= ISNULL(PC.Volume,0)
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '18'


/*************************************************************************
	TD #2588
	Update payperiodcost and volume for Vol AD&D 
*************************************************************************/
UPDATE 	DO
SET		Vol_ADD_PPP_Amount 	= ISNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
		Vol_ADD_Benefit 	= ISNULL(PC.Volume,0)
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '8'

/*************************************************************************
	TD #2588
	Update payperiodcost and volume for Basic Life
*************************************************************************/
UPDATE 	DO
SET		EE_Basic_Life_ADD_PPP 		= CAST(CAST(PC.[MonthlyPremium] * 12 / 26 as decimal(18,2)) as varchar),
		EE_Basic_Life_ADD_Volume 	= ISNULL(PC.Volume,0)
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '13'

/*************************************************************************
	TD #2588
	Update payperiodcost and volume for Basic Life
	
	TD #2846
	 Modified formula for field 23 Dependent Basic Life PPP amount to 
	 be Amount = MonthlyPremium * 12 / 26 + 009. By adding + .009 the amounts 
	 on P01 match up more consistently with what is in Campus. 
	 DO NOT CALCULATE UNLESS OPTIONID = 1 FOR PRODUCT 17.
*************************************************************************/
UPDATE 	DO
SET Dep_Basic_Life_ADD_PPP = 
	CASE  
			WHEN OPT.EmployerKey = '1' 
			THEN
					CAST(CAST((PC.[MonthlyPremium] * 12 / 26) + 0.009 as decimal(18,2)) as varchar)
			ELSE
					CAST(CAST(PC.[MonthlyPremium] * 12 / 26 as decimal(18,2)) as varchar)
	END,
		Dep_Basic_Life_ADD_Volume 	= ISNULL(PC.Volume,0)
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
--
		INNER JOIN camOptions  AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] 	= PC.[OptionsID]
--
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '17'

/*************************************************************************
	TD #2804
	Update payperiodcost and volume for Basic Life
*************************************************************************/
UPDATE 	DO
SET		STD_PPP_Amount 		= CAST(CAST(PC.[MonthlyPremium] * 12 / 26 as decimal(18,2)) as varchar),
		STD_Pretax_Flag 	= CASE PC.TaxFlag
									WHEN 1 THEN 'Y'
									ELSE 'N'
								END
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '5'

/*************************************************************************
	TD #2804
	Update payperiodcost and volume for Basic Life
*************************************************************************/
UPDATE 	DO
SET		LTD_PPP_Amount 		= CAST(CAST(PC.[MonthlyPremium] * 12 / 26 as decimal(18,2)) as varchar),
		LTD_Pretax_Flag 	= CASE PC.TaxFlag
									WHEN 1 THEN 'Y'
									ELSE 'N'
								END
FROM	DataOutUsanaP01Payroll DO
		INNER JOIN	Persons50 AS P
			ON DO.[PersonsID] = P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '6'

/*************************************************************************
	Update the Total PayPeriodCost for all Products
	TD #2588 - Updated Total_PPP_Amount to include new products above
	TD #2846 - Exclude fields 21,23,25,and 27 from the total per pay 
	period amount (field 29) when accumulating amounts. 
	These are employer paid premiums.
*************************************************************************/

update  DO
--SET	Total_PPP_Amount = convert(numeric(8,2), IsNULL(Med_Den_PPP,0)) + convert(numeric(8,2), IsNULL(HCA_PPP,0)) + convert(numeric(8,2), IsNULL(DCA_PPP,0))  + convert(numeric(8,2), IsNULL(Limited_HCA_PPP,0))  + convert(numeric(8,2), IsNULL(HSA_PPP,0)) + convert(numeric(8,2), IsNULL(Vol_EE_Life_PPP_Amount,0)) + convert(numeric(8,2), IsNULL(Vol_Spouse_Life_PPP_Amount,0))  + convert(numeric(8,2), IsNULL(Vol_Child_Life_PPP_Amount,0))  + convert(numeric(8,2), IsNULL(Vol_ADD_PPP_Amount,0))  + convert(numeric(8,2), IsNULL(EE_Basic_Life_ADD_PPP,0))  + convert(numeric(8,2), IsNULL(Dep_Basic_Life_ADD_PPP,0))  
SET	Total_PPP_Amount = convert(numeric(8,2), IsNULL(Med_Den_PPP,0)) + convert(numeric(8,2), IsNULL(HCA_PPP,0)) + convert(numeric(8,2), IsNULL(DCA_PPP,0))  + convert(numeric(8,2), IsNULL(Limited_HCA_PPP,0))  + convert(numeric(8,2), IsNULL(HSA_PPP,0)) + convert(numeric(8,2), IsNULL(Vol_EE_Life_PPP_Amount,0)) + convert(numeric(8,2), IsNULL(Vol_Spouse_Life_PPP_Amount,0))  + convert(numeric(8,2), IsNULL(Vol_Child_Life_PPP_Amount,0))  + convert(numeric(8,2), IsNULL(Vol_ADD_PPP_Amount,0))
FROM	DataOutUsanaP01Payroll DO
WHERE 	DO.mapJobsID = @intJobsID 


/*************************************************************************
	Update the EffectiveDate with the PayrollSnapDate
	Find the PayrollSnapDate.
*************************************************************************/

declare @varPayCycleID varchar(4),
	@PayrollSnapDate datetime

EXEC sp_mapGetDBRegValue	@intEmployersID,   
				@intJobsID,   
				'ConsolidatePayroll',
				@varPayCycleID OUTPUT  

set @varPayCycleID = isnull(@varPayCycleID, '60')
  
SELECT  TOP 1 @PayrollSnapDate = PayrollSnapDate   
FROM  	camPayCalendar CAL  
INNER 	JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID  
WHERE  	CYC.EmployerKey = @varPayCycleID 
AND  	CAL.PayrollFeedDate <= GetDate()  
ORDER BY  PayrollFeedDate DESC  
    
-- If todays date is less than all Payroll Feed Dates then
-- Use the earliest Payroll Feed Date available.
IF(ISNULL(@PayrollSnapDate,'') = '')
	BEGIN
		SELECT  TOP 1 @PayrollSnapDate = PayrollSnapDate   
		FROM  	camPayCalendar CAL  
		INNER 	JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID  
		WHERE  	CYC.EmployerKey = @varPayCycleID 
		ORDER BY  PayrollFeedDate ASC
	END
	


-- Update the table.
update 	DO
SET	Effective_Date = convert(varchar, @PayrollSnapDate, 101)
FROM	DataOutUsanaP01Payroll DO
WHERE 	DO.mapJobsID = @intJobsID 

	

/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN





go
dba.stagetodbo
go
