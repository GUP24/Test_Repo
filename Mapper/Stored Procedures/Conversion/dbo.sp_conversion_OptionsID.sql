create procedure stage.sp_conversion_OptionsID
								(
								@intEmployersID as  int, 
								@intJobsID 		as int,
								@vcTableName	as varchar(100),
								@vcFieldName	as varchar(100)
								)



AS


/******************************************************************
Purpose :	This Proc will convert OptionsID to its appropriate value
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
DECLARE	@vcTableName	varchar(100)
DECLARE	@vcFieldName	varchar(100)

SET @intEmployersID	= 49
SET @intJobsID		= 12
SET @vcTableName	= 'BAFFInEmployeeCoverage'
SET @vcFieldName	= 'OptionsID'

EXEC	sp_conversion_OptionsID @intEmployersID, @intJobsID, @vcTableName, @vcFieldName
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

-- Convert OptionsID
IF @intDirection = 1
	SET @vcSQL = 
		'UPDATE	ec
		SET		' + @vcFieldName + ' = o.OptionsID
		FROM	' + @vcTableName + ' AS ec
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(ec.mapEmployersID AS VARCHAR)
				INNER JOIN camOptions AS o ON o.EmployersID = ce.EmployersID
					AND o.ProductsID = ec.ProductsID
					AND o.EmployerKey = CAST(ec.' + @vcFieldName + ' AS varchar)
		WHERE	ec.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		ec.mapJobsID = ' + CAST(@intJobsID AS varchar)
ELSE
	SET @vcSQL = 
		'UPDATE	ec
		SET		' + @vcFieldName + ' = o.EmployerKey
		FROM	' + @vcTableName + ' AS ec
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(ec.mapEmployersID AS VARCHAR) 
				INNER JOIN camOptions AS o 
					ON o.EmployersID = ce.EmployersID
					AND o.OptionsID = CAST(ec.' + @vcFieldName + ' AS int)
		WHERE	ec.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		ec.mapJobsID = ' + CAST(@intJobsID AS varchar)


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
			WHEN 1 THEN 'Error! There was a problem while converting OptionsID.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
