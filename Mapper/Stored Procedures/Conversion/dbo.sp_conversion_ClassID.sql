create procedure stage.sp_conversion_ClassID
								(
								@intEmployersID as  int, 
								@intJobsID 		as int,
								@vcTableName	as varchar(100),
								@vcFieldName	as varchar(100)
								)



AS


/******************************************************************
Purpose :	This Proc will convert ClassID to its appropriate value
			depending on whether it is an inbound or an outbound job.

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
			vcTableName		- Name of the table where conversion will take place
			vcFieldName		- Name of the field where the data resides
		
Returns :   None

Authors	:	Hung Bui	06/11/2002

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

EXEC	sp_conversion_ClassID @intEmployersID, @intJobsID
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
	SET @vcSQL = 
		'UPDATE	e
		SET		' + @vcFieldName + ' = cc.eeClassID
		FROM	' + @vcTableName + ' AS e
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN camClasses AS cc 
					ON cc.EmployersID = ce.EmployersID
					AND cc.EmployerKey = CAST(e.' + @vcFieldName + ' AS varchar)
		WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar)
ELSE
	SET @vcSQL = 
		'UPDATE	e
		SET		' + @vcFieldName + ' = cc.EmployerKey
		FROM	' + @vcTableName + ' AS e
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN camClasses AS cc 
					ON cc.EmployersID = ce.EmployersID
					AND cc.eeClassID = CAST(e.' + @vcFieldName + ' AS int)
		WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar)


--PRINT (@vcSQL)
EXEC (@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem while converting ClassID.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
