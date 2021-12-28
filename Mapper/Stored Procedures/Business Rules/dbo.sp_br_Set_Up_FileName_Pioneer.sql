create procedure stage.sp_br_Set_Up_FileName_Pioneer
								(
								@intJobsID 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will initialize the date portion of the file name to today date
			with format ccyymmdd

Inputs  :   intJobsID		- Job ID
		
Returns :   None

Authors	:	Thuy Bui	05/06/2004

History:	Thuy Bui	05/06/2004		Created

Notes:		

Sample:

DECLARE	@intJobsID		int

SET @intJobsID			= 465

EXEC	sp_br_Set_Up_FileName_Pioneer @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intPeriodPos	int				

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcFileName		varchar(255)
DECLARE	@vcToday		varchar(255)
DECLARE	@vcPGPExt		char(4)
DECLARE	@vcFNExt		char(4)

/*
DECLARE	@intJobsID		int

SET @intJobsID			= 465
*/

SET @vcPGPExt = '.pgp'
SET @vcFNExt = '.txt'

-- Format today date to ccyymmdd
SELECT @vcToday = REPLACE(CONVERT(varchar, GETDATE(), 102), '.', '')


-- Get File Name 
SELECT	@vcFileName = [FileName]
FROM	mapFileLoadLocations
WHERE	mapJobsID = @intJobsID


SELECT @intPeriodPos = CHARINDEX(@vcFNExt, @vcFileName)


UPDATE	tn
SET		GetFileName = LEFT(@vcFileName, @intPeriodPos - 1) + '_' + @vcToday + @vcFNExt + @vcPGPExt
FROM	mapJobsFTP AS tn
WHERE	mapJobsID = @intJobsID
AND		GetFileName IS NOT NULL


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
			WHEN 1 THEN 'Error! There was a problem while initialize AssignmentDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
