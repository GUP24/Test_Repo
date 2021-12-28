create procedure stage.sp_br_FileSequenceNumber
				(
					@intJobsID	 		as int,
					@bitUpdateFileNamePrefix	as bit,
					@bitUpdateFileNameSuffix	as bit,
					@varZeroPad			as varchar(255),
					@varAppendValue			as varchar(255)
				)

AS


/******************************************************************
Purpose : This procedure will use the mapJobsRegisty KeyValue 'FileSequence' to increment the file number
	  used as part of the file name.  
	  

Inputs  : intJobsID			- Job ID
	  bitUpdateFileNamePrefix 	- Set to 1 to update the FileNamePrefix with the File Sequence
	  bitUpdateFileNameSuffix	- Set to 1 to update the FileNameSuffix with the File Sequence
	  varZeroPad			- Set to # of zeros to pad the field, ex '000' would be 3 digits
	  varAppendValue		- Set to value you wish to append to the prefix or suffix
		
Returns : None

Authors	: Richard W Collins		02/05/2014

History:	

Notes:	This Procedure will update all of the FileCreator steps	for a job with the FileSequenceCount JobRegistryKey

Sample:


DECLARE	@intJobsID			int
DECLARE	@bitUpdateFileNamePref		bit
DECLARE	@bitUpdateFileNameSuffix	bit
DECLARE @varZeroPad			varchar(255)
DECLARE @varAppendValue			varchar(255)

SET @intJobsID				= 3330
SET @bitUpdateFileNamePref		= 0
SET @bitUpdateFileNameSuffix		= 1
SET @varZeroPad				= '000'
SET @varAppendValue			= '_'

EXEC sp_br_FileSequenceNumber @intJobsID, @bitUpdateFileNamePref, @bitUpdateFileNameSuffix, @varZeroPad, @varAppendValue

--This will set the FileCreatorSuffix Name for all steps to _XXX where XXX is a zero padded numeric seeded 
--from the Job Registy Key FileSequenceCount value
*******************************************************************/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @varSeq 			as varchar(255)
DECLARE @intSeqLength 			as int


/*

DECLARE	@intJobsID			int
DECLARE	@bitUpdateFileNamePrefix	bit
DECLARE	@bitUpdateFileNameSuffix	bit
DECLARE @varZeroPad			varchar(255)

SET @intJobsID				= 3330
SET @vcTableName			= 0
SET @vcFieldName			= 1
SET @varZeroPad				= '000'

*/

/*************************************************************

	Determine Sequence # from mapJobsRegistyKey
	and update the file creator name (prefix, suffix or both)
	
**************************************************************/

-- Determine if FileSequenceCount Key is present in JobRegistry for this job
IF(EXISTS(SELECT * FROM	mapJobsRegistry WHERE mapjobsid = @intJobsID AND KeyValue = 'FileSequenceCount'))
BEGIN

	-- Determine if a zero pad format string is passed in
	SELECT @intSeqLength = LEN(@varZeroPad)

	IF(@intSeqLength > 0)
	BEGIN

		SELECT 	@varSeq = RIGHT(@varZeroPad + RTRIM(Value),@intSeqLength)
		FROM 	mapJobsRegistry
		WHERE 	mapjobsid = @intJobsID
		AND 	KeyValue = 'FileSequenceCount'
		
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
		
	END
	ELSE
	BEGIN
		SELECT 	@varSeq = RTRIM(Value)
		FROM 	mapJobsRegistry
		WHERE 	mapjobsid = @intJobsID
		AND	KeyValue = 'FileSequenceCount'
		
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END	
	END
	
	-- Update FileCreator Steps for this job if bitUpdateFileNamePrefix = 1
	IF(@bitUpdateFileNamePrefix = 1)
	BEGIN
		UPDATE 	FC
		SET 	FileNamePrefix = @varSeq + @varAppendValue 
		FROM 	mapFileCreator FC
		WHERE 	mapjobsid = @intJobsID
		
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
	END
	
	-- Update FileCreator Steps for this job if bitUpdateFileNamePrefix = 1
	IF(@bitUpdateFileNameSuffix = 1)
	BEGIN
		UPDATE 	FC
		SET 	FileNameSuffix = @varAppendValue + @varSeq
		FROM 	mapFileCreator FC
		WHERE 	mapjobsid = @intJobsID
		
		IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END		
	END	
	
	-- Increment FileSequence Number in Job Registry
	UPDATE 	MJ
	SET 	Value = CAST(Value as int) + 1
	FROM 	mapJobsRegistry MJ
	WHERE 	mapjobsid = @intJobsID
	AND 	KeyValue = 'FileSequenceCount'
	
	IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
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
			WHEN 1 THEN 'Error! There was a problem while initialize AdjustedHireDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
