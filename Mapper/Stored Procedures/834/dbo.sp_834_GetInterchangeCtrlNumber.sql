CREATE PROCEDURE Stage.sp_834_GetInterchangeCtrlNumber
			(
			@intEmployersID 	as int, 
			@intJobsID 		as int,
			@ISA_IEACtrlNumber 	as varchar(9) OUTPUT
			)


AS


/******************************************************************
Purpose :   To return the Interchange Control Number to be stamped
	    in ISA13 and IEA02.  These numbers must match within
	    each file, and be unique among all other files.

Inputs  :   EmployersID, JobID
		
Returns :   @ISA_IEACtrlNumber


History:    Nathan Johnson		4/23/2004	Created

*******************************************************************/
/*
declare @intEmployersID int,
	@intJobsID int
set 	@intEmployersID = 50
set	@intJobsID = 467
*/
-----------------------------------------------
SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @ControlID VARCHAR(9)

-- Set @ControlID to the LogLoadID
SELECT @ControlID = max(mapFileLoadLogID)
FROM 	DataOutBAFFHeader
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

--Print @ControlID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- If the LogLoadID is 0, -1, or null, then grab the last ISA13 we sent
-- and add 1 to it.  If this is still '1' or null, use GETDATE() in 
-- YYYYMMDD format with one trailing zero (200405010).
IF ISNULL(@ControlID, '-1') IN ('0', '-1')
BEGIN
	SELECT @ControlID = CAST(CAST(MAX(ISA13_Inter_Ctrl_Number) AS INT) + 1 AS VARCHAR)
	FROM
		(
		SELECT ISA13_Inter_Ctrl_Number FROM DataOut834ISA
		WHERE 	mapEmployersID = @intEmployersID
		AND 	mapJobsID = @intJobsID
		UNION ALL
		SELECT ISA13_Inter_Ctrl_Number FROM ArchiveDataOut834ISA
		WHERE 	mapEmployersID = @intEmployersID
		AND 	mapJobsID = @intJobsID
		) A
	IF ISNULL(@ControlID, '1') = '1' 
	BEGIN
		SET @ControlID = CONVERT(VARCHAR, GETDATE(), 112) + '0'
	END
END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


-- Add leading zeroes so it is exactly nine digits.
SET @ControlID = REPLICATE('0', 9-LEN(@ControlID)) + @ControlID

SET @ISA_IEACtrlNumber = @ControlID

/*
-- Set ISA13 and IEA02
UPDATE 	ISA 
SET 	ISA13_Inter_Ctrl_Number = @ControlID
FROM	DataOut834ISA ISA
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

UPDATE 	IEA 
SET 	IEA02_Inter_Ctrl_Number = @ControlID
FROM	DataOut834IEA IEA
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
*/

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem finding the LogLoadID'
			WHEN 2 THEN 'Error: There was a problem finding the last ISA13 value.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
Exec DBA.StagetoDBO
GO