create procedure stage.sp_Interface_USANA_P01_Payroll_2006
				(
					@intEmployersID as int, 
					@intJobsID 		as int
				)


AS


/******************************************************************
Purpose :	This Proc will do a sp_Interface_USANA_P01_Payroll pull for 2006 plan year.

Inputs  :  	EmployersID
			JobID
		
Returns :  	None


History:	Richard W Collins			10/28/2005		Created

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 64
	SET 	@intJobsID 			= 777
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
			@intJobsID,
			@intTestMode 		OUTPUT,
			@intNextYearMode	OUTPUT,
			@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
						@intJobsID, 
						NULL, 
						NULL, 
						NULL, 
						NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
				@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
					@intJobsID,
					@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
					@intJobsID,
					@varLSPrefix,
					@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
					@intJobsID,
					@intLogLoadID,
					@varLSPrefix,
					@intNextYearMode,
					@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
						@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
exec sp_DATAOUT_Usana_P01_Payroll	@intEmployersID, 
					@intJobsID,
					@intLogLoadID
*/

--Call the Dynamic Mapper stored procedure

EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intLogLoadID, 
				1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
				@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END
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

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END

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

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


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

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END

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

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	Update the PayPeriodCost for and Goal Amount HSA FSA
*************************************************************************/
update 	DO
SET	HSA_PPP = IsNULL(PC.PayPeriodCostPre,0) + IsNULL(PC.PayPeriodCostPost,0),
	HSA_Annual = IsNULL(PC.GoalAmount,0)
FROM	DataOutUsanaP01Payroll DO
JOIN 	Persons50 AS P
		ON DO.MapperID = P.MapperID
	INNER JOIN PersonCoverage50 AS PC
		ON PC.[PersonsID] = P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '22'

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
	Update the Total PayPeriodCost for all Products
*************************************************************************/

update  DO
SET	Total_PPP_Amount =  convert(numeric(8,2), IsNULL(Med_Den_PPP,0)) + convert(numeric(8,2), IsNULL(HCA_PPP,0)) + 
						convert(numeric(8,2), IsNULL(DCA_PPP,0))  + convert(numeric(8,2), IsNULL(Limited_HCA_PPP,0)) + convert(numeric(8,2), IsNULL(HSA_PPP,0)) 
FROM	DataOutUsanaP01Payroll DO
WHERE 	DO.mapJobsID = @intJobsID 

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END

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

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101
*/

-- exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUsanaP01Payroll', 'Effective_Date', 101




/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*	
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
						@intJobsID 			= @intJobsID,
						@varTableName			= '',
						@varActionFlag			= 'T',
						@varDOFieldName			= 'xxxxDate',
						@intCoverageDate		= 1,
						@varCampusVersionTable		= '50',
						@varDateMinus1Day		= 'CoverageBeginDate',
						@varProductEmployerKey		= 'xx',
						@varDateForNulls		= @varValue,
						@intConvertDateFormat		= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutxxx', 'xxxxDate',	101
		*/

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
						@vcTableName	= 'DataOUTxxx',
						@vcColumnName	= 'Fieldxxx',
						@intTimeOrDays	= 0
		*/

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11

				GOTO ERRORHANDLER
			END
	END
	

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
				@intJobsID,
				@intTestMode,
				@intLogHistory	= 1,
				@intLogErrorsToArchive = 1


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
			@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = Replace(CONVERT(varchar, GetDate(), 101), '/', '')
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
