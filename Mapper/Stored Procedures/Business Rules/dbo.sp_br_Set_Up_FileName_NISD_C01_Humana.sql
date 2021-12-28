create procedure stage.sp_br_Set_Up_FileName_NISD_C01_Humana
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will initialize the date portion of the file name to today date
			with format ccyymmdd

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
		
Returns :   None

Authors	:	Hung Bui	04/29/2003

History:	Thuy Bui	04/22/2004		Modified
										File that Lou sent is one day behind

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 24
SET @intJobsID			= 254

EXEC	sp_br_Set_Up_FileName_NISD_C01_Humana @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcFNPrefix		varchar(255)
DECLARE	@vcFNSuffix		varchar(255)
DECLARE	@vcToday		varchar(255)
DECLARE	@vcYesterday	varchar(255)
DECLARE	@vcPGPExt		char(4)

/*
DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 24
SET @intJobsID			= 254
*/

SET @vcPGPExt = '.pgp'

-- Format today date to ccyymmdd
SELECT @vcYesterday = REPLACE(CONVERT(varchar, DATEADD(d, -1, GETDATE()), 102), '.', '')
SELECT @vcToday = REPLACE(CONVERT(varchar, GETDATE(), 102), '.', '')


-- Get File Name prefix and suffix
SELECT	@vcFNPrefix = ISNULL(FileNamePrefix, ''),
		@vcFNSuffix = ISNULL(FileNameSuffix, '')
FROM	mapFileCreator
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID


UPDATE	tn
SET		GetFileName = @vcFNPrefix + @vcYesterday + @vcPGPExt
FROM	mapJobsFTP AS tn
WHERE	mapJobsID = @intJobsID
AND		GetFileName IS NOT NULL


UPDATE	tn
SET		FileName = @vcFNPrefix + @vcToday + @vcFNSuffix
FROM	mapFileLoadLocations AS tn
WHERE	mapJobsID = @intJobsID


UPDATE	tn
SET		FileName = @vcToday
FROM	mapFileCreator AS tn
WHERE	mapJobsID = @intJobsID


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
