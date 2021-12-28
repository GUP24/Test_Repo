CREATE PROCEDURE stage.sp_TC_StampTermDate
								(
								@intEmployersID 		int, 
								@intJobsID 				int,
								@varTableName			varchar(500),
								@varActionFlag			varchar(5) = 'T',
								@varDOFieldName			varchar(255),
								@intCoverageDate		int,
								@varCampusVersionTable	varchar(5),
								@varDateMinus1Day		varchar(255),
								@varProductEmployerKey	varchar(30),
								@varDateForNulls		varchar(50),
								@intConvertDateFormat	int,
								@TermOnly				int = 1,
								@intUseEmployerKey		int = 0,
								@varDOMapperID			varchar(50) = 'MapperID',
								@varMapperID			varchar(50) = 'MapperID',
								@varActionFlagFieldName	varchar(50) = 'ActionFlag',
								@intNeverUseEmployerKey	int = 0,
								@intPrintSQLOnly		int = 0
								)

AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   intEmployersID
			intJobID
			varTableName
			varRecordType			- 	This will typically be 'T' so that we will just 
										Update records that have a T
			varDOFieldName 			- 	The DataOut Field Name to Update
			intCoverageDate 		- 	This says where to get the CoverageDate from
										1 = PersonCoverage Table
										2 = DependentCoverage Table
			varCampusVersionTable 	- 	This will be appended to the Person / PersonCoverage...names
										like '45' ...this will make PersonCoverage PersonCoverage45
			varDateMinus1Day 		- 	this will be a field that we will subtract 1 day from 
								...		will be linked to the intCoverageDate Field
			varProductEmployerKey	- 	The ProductID to link
			varDateForNulls			-  	This will be the Date to use if the Date is still null
			varMapperID				-	Override for Default Join between Personsxx table and DO table 'MapperID' is default for DO table join.
			varActionFlagFieldName	-	ActionFlag Field Name - defaults to ActionFlag
			@intNeverUseEmployerKey	-	Overrides logic which selects whether or not to use ProductBAFFCode field if present when
										joining to camProducts.  (Support for multiple calls to this for a single job).
			intPrintSQLOnly			-	Debug Print Parameter, 0 = Execute SQL, 1 = Print SQL
		
Returns :   None

Authors	:	Christopher Richards		6/5/2003

History:	Thuy Bui					12/16/2003	Modified
										Change
											"AND		DO.' + @varDOFieldName + ' = NULL'"
										TO
											"AND		DO.[' + @varDOFieldName + '] IS NULL'"
											
			Thuy Bui					02/23/2004	Modified
													Do not send new record with term date

			Thuy Bui					05/04/2004	Modified
													Use CoverageEndDate if it is not null
													
			Thuy Bui					05/24/2004	Modified
													Added "AND DO.[ProductBAFFCode] = PROD.[EmployerKey]" for
													correct product join
			Thuy Bui					09/24/2004	Per conversation with Sharon
													If a record is a term (ActionFlag = 'T') and
														the coverage is currently opt out and
														CoverageBeginDate == ProductPlanStartDate
													Do not send the record
			Thuy Bui					12/06/2004	Use ISNULL(DO.[ActionFlag], '') so we don't compare nulls													
			Thuy Bui					12/14/2004	Set @intUseEmployerKey = 1 if there are ProductBAFFCode field
			Thuy Bui					12/31/2004	Use PC.CovergeEndDate if it is not null
			Thuy Bui					01/21/2005	Per conversation with Sharon, REMOVE the below logic
													If a record is a term (ActionFlag = 'T') and
														the coverage is currently opt out and
														CoverageBeginDate == ProductPlanStartDate
													Do not send the record
													
			Richard W Collins			07/22/2005	Added Code to allow Joins on Persons and DO table with a Column other than 'MapperID' for DO
													Added Debug Print optional Parameter.
											
			Richard W Collins			03/14/2006	TD #1114 (BAEDI) - New functionality for several jobs
													Added Code to send a customized ActionFlag field name 
													Added code to override intEmployerKey
Notes:		

Sample:

DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

EXEC 	sp_TC_StampTermDate	@intEmployersID 		= 1, 
							@intJobsID 				= 107,
							@varTableName			= 'DataOutPtekC01CignaSubscriber',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'MedicalBenefitCancellationDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 112,
							@TermOnly				= 1,
							@intUseEmployerKey		= 0

SELECT	@varValue
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varSQL			varchar(8000)
DECLARE	@varSourceDate	varchar(500)

/*
DECLARE		@intEmployersID 		int, 
			@intJobsID 				int,
			@varTableName			varchar(500),
			@varActionFlag			varchar(5),
			@varDOFieldName			varchar(255),
			@intCoverageDate		int,
			@varCampusVersionTable	varchar(5),
			@varDateMinus1Day		varchar(255),
			@varProductEmployerKey	varchar(30),
			@varDateForNulls		varchar(50),
			@intConvertDateFormat	int
			
SELECT		@intEmployersID 		= 1, 
			@intJobsID 				= 107,
			@varTableName			= 'DataOutPtekC01CignaSubscriber',
			@varActionFlag			= 'T',
			@varDOFieldName			= 'MedicalBenefitCancellationDate',
			@intCoverageDate		= 1,
			@varCampusVersionTable	= '45',
			@varDateMinus1Day		= 'CoverageBeginDate',
			@varProductEmployerKey	= '1',
			@varDateForNulls		= @varValue,
			@intConvertDateFormat	= 999
*/



IF EXISTS(
			SELECT	sc.*
			FROM	sys.objects AS so
					INNER JOIN sys.columns AS sc ON 	sc.object_id 	= 	so.object_id
												AND	sc.[name]	=	'ProductBAFFCode'
			WHERE	so.[name] = @varTableName
		)
	SET @intUseEmployerKey = 1
ELSE
	SET @intUseEmployerKey = 0

-- New override logic
IF @intNeverUseEmployerKey = 1
	SET @intUseEmployerKey = 0

SET	@varSQL = ''

IF	@intCoverageDate = 1
	BEGIN
		IF @intUseEmployerKey = 1
			SET	@varSQL = 	'
							UPDATE	DO
							SET		[' + @varDOFieldName + '] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[' + @varDateMinus1Day + ']))
							FROM	' + @varTableName + ' AS DO
									INNER JOIN Persons' + @varCampusVersionTable + ' AS P 			ON 	DO.[' + @varDOMapperID + '] 						= 	P.[' + @varMapperID + ']
									INNER JOIN PersonCoverage' + @varCampusVersionTable + ' AS PC 	ON 	P.[PersonsID] 						= 	PC.[PersonsID]
									INNER JOIN camProducts AS PROD 									ON 	PC.[ProductsID]						= 	PROD.[ProductsID]
																									AND ISNULL(DO.[ProductBAFFCode], '''') 	= 	PROD.[EmployerKey]
																									AND	PROD.[EmployerKey] 					= 	''' + @varProductEmployerKey + '''
							WHERE	DO.[mapJobsID] 					= 	' + CAST(@intJobsID as varchar) + '
							AND		ISNULL(DO.[' + @varActionFlagFieldName + '], '''') 	= 	''' + @varActionFlag + ''''
		ELSE						
			SET	@varSQL = 	'
							UPDATE	DO
							SET		[' + @varDOFieldName + '] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[' + @varDateMinus1Day + ']))
							FROM	' + @varTableName + ' AS DO
									INNER JOIN Persons' + @varCampusVersionTable + ' AS P 			ON 	DO.[' + @varDOMapperID + '] 		= 	P.[' + @varMapperID + ']
									INNER JOIN PersonCoverage' + @varCampusVersionTable + ' AS PC 	ON 	P.[PersonsID] 		= 	PC.[PersonsID]
									INNER JOIN camProducts AS PROD 									ON 	PC.[ProductsID] 	= 	PROD.[ProductsID]
																									AND	PROD.[EmployerKey] 	= 	''' + @varProductEmployerKey + '''
							WHERE	DO.[mapJobsID] 					= 	' + CAST(@intJobsID as varchar) + '
							AND		ISNULL(DO.[' + @varActionFlagFieldName + '], '''') 	= 	''' + @varActionFlag + ''''
	END
ELSE
	BEGIN
		IF @intCoverageDate = 2
			BEGIN
				IF @intUseEmployerKey = 1
					SET	@varSQL = 	'
									UPDATE	DO
									SET		' + @varDOFieldName + ' = ISNULL(DC.[CoverageEndDate], DATEADD(day, -1, DC.[' + @varDateMinus1Day + ']))
									FROM	' + @varTableName + ' AS DO
											INNER JOIN Dependents' + @varCampusVersionTable + ' AS D 			ON 	DO.[' + @varDOMapperID + '] 						= 	D.[' + @varMapperID + ']
											INNER JOIN Persons' + @varCampusVersionTable + ' AS P 				ON 	D.[PersonsID] 						= 	P.[PersonsID]
											INNER JOIN PersonCoverage' + @varCampusVersionTable + ' AS PC 		ON 	P.[PersonsID] 						= 	PC.[PersonsID]
											INNER JOIN DependentCoverage' + @varCampusVersionTable + ' AS DC 	ON 	D.[DependentsID] 					= 	DC.[DependentsID]
																												AND PC.[PersonsCoverageID] 				= 	DC.[PersonsCoverageID]
											INNER JOIN camProducts AS PROD 										ON 	PC.[ProductsID] 					= 	PROD.[ProductsID]
																												AND ISNULL(DO.[ProductBAFFCode], '''') 	= 	PROD.[EmployerKey]
																												AND	PROD.[EmployerKey] 					= 	''' + @varProductEmployerKey + '''
									WHERE	DO.[mapJobsID] 					= 	' + CAST(@intJobsID as varchar) + '
									AND		ISNULL(DO.[' + @varActionFlagFieldName + '], '''') 	= 	''' + @varActionFlag + ''''
				ELSE			
					SET	@varSQL = 	'
									UPDATE	DO
									SET		' + @varDOFieldName + ' = ISNULL(DC.[CoverageEndDate], DATEADD(day, -1, DC.[' + @varDateMinus1Day + ']))
									FROM	' + @varTableName + ' AS DO
											INNER JOIN Dependents' + @varCampusVersionTable + ' AS D 			ON 	DO.[' + @varDOMapperID + '] 			= 	D.[' + @varMapperID + ']
											INNER JOIN Persons' + @varCampusVersionTable + ' AS P 				ON 	D.[PersonsID] 			= 	P.[PersonsID]
											INNER JOIN PersonCoverage' + @varCampusVersionTable + ' AS PC 		ON 	P.[PersonsID] 			= 	PC.[PersonsID]
											INNER JOIN DependentCoverage' + @varCampusVersionTable + ' AS DC 	ON 	D.[DependentsID] 		= 	DC.[DependentsID]
																												AND PC.[PersonsCoverageID] 	= 	DC.[PersonsCoverageID]
											INNER JOIN camProducts AS PROD 										ON 	PC.[ProductsID] 		= 	PROD.[ProductsID] 
																												AND	PROD.[EmployerKey] 		= 	''' + @varProductEmployerKey + '''
									WHERE	DO.[mapJobsID] 					= 	' + CAST(@intJobsID as varchar) + '
									AND		ISNULL(DO.[' + @varActionFlagFieldName + '], '''') 	= 	''' + @varActionFlag + ''''
			END
	END


If (@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE	
	EXEC (@varSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/*
	Update anyone that is still NULL to the NULL Param passed in
*/
SET	@varSQL = 	
	'
	UPDATE	DO
	SET		' + @varDOFieldName + ' = ''' + @varDateForNulls + '''
	FROM	' + @varTableName + ' AS DO
	WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
	AND		DO.[mapEmployersID] = ' + CAST(@intEmployersID as varchar) + '
	AND		ISNULL(DO.[' + @varActionFlagFieldName + '], '''') = ''' + @varActionFlag + '''
	AND		DO.[' + @varDOFieldName + '] IS NULL
	'

If (@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE	
	EXEC (@varSQL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/*
	Change the Date format for the Field that we updated
*/
IF	@intConvertDateFormat IS NOT NULL
	BEGIN
		exec sp_br_ChangeDateFormat	@intEmployersID, 
									@intJobsID, 
									@varTableName, 
									@varDOFieldName, 
									@intConvertDateFormat


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 3

				GOTO ERRORHANDLER
			END
	END


IF @TermOnly = 1
	BEGIN
		SET	@varSQL = 	
			'
			UPDATE	DO
			SET		[ErrorFlag] = ''99''
			FROM	' + @varTableName + ' AS DO
			WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID as varchar) + '
			AND		DO.[mapEmployersID] = ' + CAST(@intEmployersID as varchar) + '
			AND		ISNULL(DO.[' + @varActionFlagFieldName + '], '''') = ''N''
			AND		DO.[' + @varDOFieldName + '] IS NOT NULL
			'

	If (@intPrintSQLOnly = 1)
		PRINT (@varSQL)
	ELSE	
		EXEC (@varSQL)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4

				GOTO ERRORHANDLER
			END
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Update Termination Date!'
			WHEN 2 THEN 'Error There was a Problem Update Null Termination Date!'
			WHEN 3 THEN 'Error There was a Problem Convert Date Format!'
			WHEN 4 THEN 'Error There was a Problem Update TermOnly!'
			WHEN 5 THEN 'Error There was a Problem Update ErrorFlag!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
