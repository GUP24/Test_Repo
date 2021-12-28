CREATE PROCEDURE stage.sp_TrackChanges_ICW_C03_VSP
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the ICW C03 VSP Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		12/02/2002

History:	Thuy Bui		12/16/2005		TD #785, ICW-C03-VSP: Old addresses sent on terminations

Notes:		

Sample:

exec 	sp_TrackChanges_ICW_C03_VSP 25, 276, 1, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 25
	SET @intJobsID 				= 276
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

SET	@varTableName = 'DataOutICWC03VSPSubscriber'

EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'CoverageEndDate',
								@intCoverageDate		= 1,
								@varCampusVersionTable	= '45',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '1',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 112,
								@TermOnly				= 1,
								@intUseEmployerKey		= 0


SET	@varTableName = 'DataOutICWC03VSPDependent'

EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'CoverageEndDate',
								@intCoverageDate		= 2,
								@varCampusVersionTable	= '45',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '1',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 112,
								@TermOnly				= 1,
								@intUseEmployerKey		= 0


--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC03VSPSubscriber', 'CoverageEndDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC03VSPDependent', 'CoverageEndDate',	112


/**********************************************************************************************	
--		Error the records that we have already sent as Termd - Subscriber
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutICWC03VSPSubscriber DO
		INNER JOIN ArchiveDataOutICWC03VSPSubscriber ADO 
			ON DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag IS NULL
AND		DO.ErrorFlag IS NULL
AND		(
			DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
			AND	DO.CoverageEndDate IS NOT NULL
			AND	ADO.CoverageEndDate IS NOT NULL
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Error the records that we have already sent as Termd - Dependent
**********************************************************************************************/
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutICWC03VSPDependent DO
		INNER JOIN ArchiveDataOutICWC03VSPDependent ADO 
			ON DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag IS NULL
AND		DO.ErrorFlag IS NULL
AND		(
			DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
			AND	DO.CoverageEndDate IS NOT NULL
			AND	ADO.CoverageEndDate IS NOT NULL
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1


/**********************************************************************************************	
		TD #785, ICW-C03-VSP: Old addresses sent on terminations
**********************************************************************************************/
UPDATE	DO
SET		[SSN]			=	P.[SSN],                                                        -- [SSN]
		[LastName]		=	P.[LastName],                                                   -- [LastName]
		[FirstName]		=	P.[FirstName],                                                  -- [FirstName]
		[Gender]		=	CAST(P.[eeGenderID] AS varchar),                                -- [Gender]
		[DateOfBirth]	=	CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
		[Address]		=	P.[Address],                                                    -- [Address]
		[Address2]		=	P.[Address2],                                                   -- [Address2]
		[City]			=	P.[City],                                                       -- [City]
		[State]			=	P.[State],                                                      -- [State]
		[Zip]			=	P.[Zip],                                                        -- [Zip]
		[Phone]			=	P.[HomePhone],                                                  -- [Phone]
		[Country]		=	P.[Country]                                                    -- [Country]
FROM 	DataOutICWC03VSPSubscriber AS DO
		INNER JOIN Persons45 P	ON	P.[mapJobsID]	=	DO.[mapJobsID]
								AND	P.[MapperID]	=	DO.[MapperID]
WHERE 	DO.mapJobsID = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


UPDATE	DO
SET		[SubscriberSSN]	=	P.[SSN],                                                        -- [SSN]
		[LastName]		=	D.[LastName],                                                   -- [LastName]
		[FirstName]		=	D.[FirstName],                                                  -- [FirstName]
		[Gender]		=	CAST(D.[eeGenderID] AS varchar),                                -- [Gender]
		[DateOfBirth]	=	CAST(D.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
		[DependentSSN]	=	D.[SSN]
FROM 	DataOutICWC03VSPDependent AS DO
		INNER JOIN Persons45 P		ON	P.[mapJobsID]	=	DO.[mapJobsID]
									AND	P.[MapperID]	=	DO.[MapperID]
		INNER JOIN Dependents45	D	ON 	D.[mapJobsID]	=	P.[mapJobsID]
									AND	D.PersonsID 	= 	P.PersonsID
WHERE 	DO.mapJobsID = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


DECLARE	@varTableNameD			varchar(100)


SET	@varTableName = 'DataOutICWC03VSPSubscriber'
SET	@varTableNameD = 'DataOutICWC03VSPDependent'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableName
EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableNameD


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 	'SSN'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 	'SubscriberSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 	'DependentSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 	'DateOfBirth',			112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 	'DateOfBirth',			112

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 	'Phone', '-', ''


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with tracking the changes process'
			WHEN 2 THEN 'Error There was a Problem Insert the Records into the DataOut Table Subscriber.'
			WHEN 3 THEN 'Error There was a Problem Insert the Records into the DataOut Table Dependent.'
			WHEN 4 THEN 'Error There was a Problem Set Coverage End Date for termed records, Subscriber.'
			WHEN 5 THEN 'Error There was a Problem Set Coverage End Date for termed records, Dependent.'
			WHEN 6 THEN 'Error There was a Problem Error the records that we have already sent as Termd - Subscriber.'
			WHEN 7 THEN 'Error There was a Problem Error the records that we have already sent as Termd - Dependent.'
			WHEN 8 THEN 'Error There was a Problem Insert the New Record into the History Table - Subscriber.'
			WHEN 9 THEN 'Error There was a Problem Insert the New Record into the History Table - Dependent.'
			WHEN 10 THEN 'Error There was a Problem Delete the Old Record from the Table - Subscriber.'
			WHEN 11 THEN 'Error There was a Problem Insert the Records into the ArchiveTermd Table - Subscriber.'
			WHEN 12 THEN 'Error There was a Problem Delete the Old Record from the Table - Dependent.'
			WHEN 13 THEN 'Error There was a Problem Insert the Records into the ArchiveTermd Table - Subscriber.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
