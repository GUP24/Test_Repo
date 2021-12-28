create procedure stage.sp_Interface_ICW_P01_SemiMonthly_Payroll
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)

AS

/******************************************************************
Purpose :	This Proc will do a Sapient P02 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			08/20/2002

History:	Hung Bui			08/20/2002	Created
			Hung Bui			02/25/2003	Version 1.8. More changes
	
			Hung Bui			03/21/2003	Version 1.9. More changes

			Thuy Bui			09/30/2003	Version 2003.13
											Added Option 2 to Product 30

			Thuy Bui			01/06/2004	Version 2004.03

			Richard W Collins	11/29/2004	Error Out any Product 13 records which appear due to a change in Salary 
											(Volume) Per TD #2277

			Nathan Johnson		12/21/2004	Added product 6 (LTD) to the above exclusion per TD #2649.
			
			Thuy Bui			07/01/2005	Document Revision #2005.06 
											Updated Appendix A with flex id values.

			Thuy Bui			12/20/2005	TD #809, Document Revision #2005.09, Revised by:  Deirdre Dwane, On: 12/19/2005
											Details: Added New Flex ID’s for BC HDP ASITE=150910,  BC HDP CA ICW/ACORP=150911, and
											BC HDP OOS ICW/ACORP=150912  - Column E and D Modified and updated 2006 Schedule.

			Thuy Bui			01/28/2006	TD #982, ICW P01 added FlexID (153441)	
			
			Thuy Bui			05/11/2006	TD #1332, 
											ICW-P01-Payroll: Updated Options for Product 1 and 5 including Flex ID's
			
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 25
SET	@intJobsID 			= 333

exec 	sp_Interface_ICW_P01_SemiMonthly_Payroll @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE	@varTableName			varchar(100)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 25
	SET 	@intJobsID 			= 333
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutICWP01Payroll'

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
		SET		@intError = 2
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
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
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
		SET		@intError = 5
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
		SET		@intError = 6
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

--Move the Data from Campus to ...45 Tables
exec sp_get_Mapper45_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_ICW_P01_SemiMonthly_Payroll		@intEmployersID, 
												@intJobsID,
												@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutICWP01Payroll'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULE
*************************************************************************/
-- Code
UPDATE	DO
SET		[Code] =
			CASE
				WHEN [ProductsID] = '1' THEN
					CASE
						WHEN [OptionsID] = '1' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100417'
								WHEN [ClassID] IN ('4', '5') 			THEN '100422'
								ELSE Null
							END
						WHEN [OptionsID] = '2' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100418'
								WHEN [ClassID] IN ('4', '5') 			THEN '100423'
								ELSE Null
							END
						WHEN [OptionsID] = '3' THEN '100419'
						WHEN [OptionsID] = '4' THEN '100420'
						--	TNB 20051220 CODECHANGE
						WHEN [OptionsID] = '5' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '150911'
								WHEN [ClassID] IN ('4', '5') 			THEN '150910'
								ELSE Null
							END
						WHEN [OptionsID] = '6' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '117181'
								WHEN [ClassID] IN ('4', '5') 			THEN '117180'
								ELSE Null
							END
						--	TNB 20051220 CODECHANGE
						WHEN [OptionsID] = '7' THEN '150912'
						--	TNB 20050118 CODECHANGE
						WHEN [OptionsID] = '8' THEN '153441'
						WHEN [OptionsID] = '9' THEN '158628'
						WHEN [OptionsID] = '99' THEN 
							CASE
								WHEN [State] = 'CA' THEN
									CASE
										WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100417'
										WHEN [ClassID] IN ('4', '5') 			THEN '100422'
										ELSE Null
									END
								WHEN [State] = 'OR' THEN '100421'
								WHEN [State] IN ('AZ', 'CO', 'FL', 'NV', 'WA') 						THEN '100419'
								ELSE '100420'
							END
						ELSE Null
					END
				WHEN [ProductsID] = '2' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2', '99') THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100424'
								WHEN [ClassID] IN ('4', '5') 			THEN '100425'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '5' THEN
					CASE
						WHEN [OptionsID] = '1' THEN '100438'
						WHEN [OptionsID] = '3' THEN '159314'
						ELSE NULL
					END
				WHEN [ProductsID] = '6' THEN
					CASE
						WHEN [OptionsID] = '1' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100437'
								WHEN [ClassID] IN ('4', '5') 			THEN '100436'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '8' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2') THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '101033'
								WHEN [ClassID] IN ('4', '5') 			THEN '101032'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '106880'
								WHEN [ClassID] IN ('4', '5') 			THEN '106879'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '13' THEN
					CASE
						WHEN [OptionsID] IN ('6', '7', '8', '9', '10') THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') THEN 
									CASE
										WHEN CAST([DependentsCount] AS int) > 0 THEN '106035'

										ELSE '106034'
									END
								WHEN [ClassID] IN ('4', '5') THEN
									CASE
										WHEN CAST([DependentsCount] AS int) > 0 THEN '106036'

										ELSE '106037'
									END
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '14' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2') THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100440'
								WHEN [ClassID] IN ('4', '5') 			THEN '100439'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '106874'
								WHEN [ClassID] IN ('4', '5') 			THEN '106873'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '16' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2') THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100440'
								WHEN [ClassID] IN ('4', '5') 			THEN '100439'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '106874'
								WHEN [ClassID] IN ('4', '5') 			THEN '106873'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '18' THEN
					CASE
						WHEN [OptionsID] = '1' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100440'
								WHEN [ClassID] IN ('4', '5') 			THEN '100439'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '106874'
								WHEN [ClassID] IN ('4', '5') 			THEN '106873'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = 'SLF' THEN
					CASE
						WHEN ([OptionsID14] IN ('1', '2')) OR ([OptionsID16] IN ('1', '2')) OR ([OptionsID18] = '1') THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100440'
								WHEN [ClassID] IN ('4', '5') 			THEN '100439'
								ELSE Null
							END
						WHEN ([OptionsID14] = '99') AND ([OptionsID16] = '99') AND ([OptionsID18] = '99') THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '106874'
								WHEN [ClassID] IN ('4', '5') 			THEN '106873'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '19' THEN
					CASE
						WHEN [OptionsID] = '1' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100430'
								WHEN [ClassID] IN ('4', '5') 			THEN '100429'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '106867'
								WHEN [ClassID] IN ('4', '5') 			THEN '106866'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '20' THEN
					CASE
						WHEN [OptionsID] = '1' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100427'
								WHEN [ClassID] IN ('4', '5') 			THEN '100426'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '106865'
								WHEN [ClassID] IN ('4', '5') 			THEN '106864'
								ELSE Null
							END
						ELSE Null
					END
				WHEN [ProductsID] = '30' THEN
					CASE
						WHEN [OptionsID] = '1' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '100432'
								WHEN [ClassID] IN ('4', '5') 			THEN '100431'
								ELSE Null
							END
						WHEN [OptionsID] = '2' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '115766'
								WHEN [ClassID] IN ('4', '5') 			THEN '115764'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN
							CASE
								WHEN [ClassID] IN ('1', '2', '3', '6') 	THEN '115767'
								WHEN [ClassID] IN ('4', '5') 			THEN '115765'
								ELSE Null
							END
						ELSE Null
					END
				ELSE Null
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag IS Null


-- CoverageLevel
UPDATE	DO
SET		[CoverageLevel] =
			CASE
				WHEN [ProductsID] IN ('1', '2') THEN
					CASE
						--	TNB 20051220 CODECHANGE
						WHEN [OptionsID] IN ('1', '2', '3', '4', '5', '6', '7', '8', '9') THEN
							CASE
								WHEN [eeCoverageLevelsID] = '1' 	THEN '15'
								WHEN [eeCoverageLevelsID] = '3' 	THEN '2'
								WHEN [eeCoverageLevelsID] = '9' 	THEN '6'
								WHEN [eeCoverageLevelsID] = '12'	THEN '3'
								WHEN [eeCoverageLevelsID] = '22'	THEN '7'
								WHEN [eeCoverageLevelsID] = '42' 	THEN '8'
								WHEN [eeCoverageLevelsID] = '43' 	THEN '4'
								WHEN [eeCoverageLevelsID] = '48' 	THEN '5'
								WHEN [eeCoverageLevelsID] = '49' 	THEN '9'
								ELSE Null
							END
						WHEN [OptionsID] = '99' THEN '10'
					END
				WHEN [ProductsID] = '5' THEN
					CASE
						WHEN [OptionsID] IN ('1', '3') THEN '0'
						
						ELSE Null
					END
				WHEN [ProductsID] = '6' THEN
					CASE
						WHEN [OptionsID] = '1' THEN '0'
						
						ELSE Null
					END
				WHEN [ProductsID] = '8' THEN
					CASE
						WHEN [OptionsID] = '1' THEN '15'
						WHEN [OptionsID] = '2' THEN '8'
						WHEN [OptionsID] = '99' THEN '10'
						
						ELSE Null
					END
				WHEN [ProductsID] = '13' THEN Null
					/*
					CASE
						WHEN [OptionsID] IN ('1', '2', '3', '4') THEN 
							CASE
								WHEN CAST([DependentsCount] AS int) > 0 THEN '1'
								
								ELSE '0'
							END
						WHEN [OptionsID] = '5' THEN 
							CASE
								WHEN CAST([DependentsCount] AS int) > 0 THEN '150'
								
								ELSE '50'
							END
						ELSE Null
					END
					*/
				WHEN [ProductsID] = 'SLF' THEN
					CASE
						WHEN [OptionsID14] IN ('1', '2') 	AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 	THEN '15'
						WHEN [OptionsID14] IN ('1', '2') 	AND [OptionsID16] IN ('1', '2') AND [OptionsID18] = '99' 	THEN '2'
						WHEN [OptionsID14] IN ('1', '2') 	AND [OptionsID16] IN ('1', '2') AND [OptionsID18] = '1' 	THEN '8'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('1', '2') AND [OptionsID18] = '99' 	THEN '11'
						WHEN [OptionsID14] = '99' 			AND [OptionsID16] IN ('1', '2') AND [OptionsID18] = '1' 	THEN '12'
						-- WHEN [OptionsID14] = '99' 			AND [OptionsID16] = '99' 		AND [OptionsID18] = '99' 	THEN '10'
						ELSE Null
					END
				WHEN [ProductsID] = '19' THEN
					CASE
						WHEN [OptionsID] = '1' 	THEN '-1'
						ELSE Null
					END
				WHEN [ProductsID] = '20' THEN
					CASE
						WHEN [OptionsID] = '1' 	THEN '-1'
						ELSE Null
					END
				WHEN [ProductsID] = '30' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2') THEN '0'
						ELSE Null
					END
				ELSE Null
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID


-- Basis
UPDATE	DO
SET		[Basis] =
			CASE
				WHEN [ProductsID] = '8' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2') THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '13' THEN
					CASE
						WHEN [OptionsID] = '10' THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '14' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2') THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '16' THEN
					CASE
						WHEN [OptionsID] IN ('1', '2') THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = '18' THEN
					CASE
						WHEN [OptionsID] = '1' THEN [Volume]
						ELSE Null
					END
				WHEN [ProductsID] = 'SLF' THEN [Volume]

				ELSE '0'
			END
FROM	DataOutICWP01Payroll AS DO
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag IS Null


/***********************************************************
		Add Negative Sign to CostPerPay for Flex products
***********************************************************/
UPDATE 	DO
SET 	[CostPerPay] = '-' + LTrim(RTrim([CostPerPay]))
FROM	DataOutICWP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ProductsID] IN ('19', '20')
AND		ISNULL([CostPerPay], '0') != '0'
AND		CAST([CostPerPay] AS Float) > 0


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageBeginDate', 	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageEndDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ProductPlanStartDate', 101


IF @intTrackChanges = 1 
	exec sp_TrackChanges_ICW_P01_SemiMonthly_Payroll	@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

-- 	
--	Richard W Collins	11/29/04
-- 	Error Out any Product 13 records which appear due to a change in Salary (Volume)
--	Per TD #2277
--
/* Nathan Johnson 12/21/2004 : added product 6 (LTD) to this exclusion per TD #2649 */
-- 	TNB 20050106 CODECHANGE
--	Moved to track changes
/*
UPDATE		DataOutICWP01Payroll
SET		ErrorFlag = 130
FROM  		DataOutICWP01Payroll   DO  
INNER JOIN 	ArchiveDataOutICWP01Payroll  ADO  
  		ON 	DO.[MapperID] 	 =	ADO.[MapperID]  
		AND 	DO.[mapJobsID]   = 	ADO.[mapJobsID]  
		AND  	DO.[ProductsID]  =  	ADO.[ProductsID]  
		AND 	DO.[Volume]  	!= 	ADO.[Volume]  
WHERE  		DO.[mapJobsID] = @intJobsID  
AND  		DO.[ErrorFlag] IS NULL  
AND  		DO.[ProductsID] IN ('6', '13')
AND	
	(
		(
			DO.[ClassID] in ('1','2','3','6')
		AND	ADO.[ClassID] in ('1','2','3','6')
		)
	OR
		(
		DO.[ClassID] in ('4','5')
		AND	ADO.[ClassID] in ('4','5')
		)
	)
*/


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
/*
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
