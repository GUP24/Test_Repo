CREATE PROCEDURE stage.sp_br_ClassDate
								(
								@intEmployersID as int, 
								@intJobsID 		as int,
								@vcTableName	as varchar(100),
								@vcFieldName	as varchar(100),
								@vcFieldVal		as varchar(25),
								@vcDfltField	as varchar(100) = '[HireDate]'
								)

AS


/******************************************************************
Purpose :	This Proc will initialize ClassDate field to a specified date if it is null.

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
			vcTableName		- Name of the table where conversion will take place
			vcFieldName		- Name of the field where the data resides
			vcFieldVal		- Set FieldValue to this value
		
Returns :   None

Authors	:	Hung Bui	06/11/2002

History:	Hung Bui	06/11/2002		Created
			Hung Bui	10/31/2002		Modified
										Default ClassDate to HireDate

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int
DECLARE	@vcTableName	varchar(100)
DECLARE	@vcFieldName	varchar(100)
DECLARE	@vcFieldVal		varchar(25)

SET @intEmployersID	= 49
SET @intJobsID		= 12
SET @vcTableName	= 'BAFFInEmployees'
SET @vcFieldName	= 'HireDate'
SET @vcFieldVal		= SomeDate

EXEC	sp_br_ClassDate @intEmployersID, @intJobsID, @vcTableName, @vcFieldName, @vcFieldVal
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)


SELECT	@intDirection =
			CASE Direction
				WHEN 'IN' THEN 1
				ELSE 2
			END
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

IF @intDirection = 1
	IF @intEmployersID = 49
		SET @vcSQL = 
			'
			UPDATE	e
			SET		' + @vcFieldName + ' = 
						CASE
							WHEN TerminationDate IS NOT NULL THEN 
								CASE
									WHEN CAST(''' + @vcFieldVal + ''' AS datetime)  > CAST(TerminationDate AS datetime) THEN TerminationDate
									ELSE ''' + @vcFieldVal + ' ''
								END
							ELSE ''' + @vcFieldVal + ''' 
						END
			FROM	' + @vcTableName + ' AS e
			WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
			AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
			AND		' + @vcFieldName + ' IS NULL
			'
	ELSE
		SET @vcSQL = 
			'
			UPDATE	e
			SET		' + @vcFieldName + ' = ''' + @vcFieldVal + '''
			FROM	' + @vcTableName + ' AS e
			WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
			AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
			AND		' + @vcFieldName + ' IS NULL
			'
ELSE
	RETURN

--PRINT (@vcSQL)
EXEC (@vcSQL)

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
			WHEN 1 THEN 'Error! There was a problem while initialize ClassDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
