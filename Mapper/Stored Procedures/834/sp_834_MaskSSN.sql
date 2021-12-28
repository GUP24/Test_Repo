CREATE PROCEDURE [STAGE].sp_834_MaskSSN
				(
				@intEmployersID int, 
				@intJobsID 	int
				)


AS


/******************************************************************
Purpose :   This Proc will Mask out all but the last 4 digits of
	    a Subscriber's or Dependent's SSN with X's.

Inputs  :   EmployersID, JobID
		
Returns :   None

Authors	:   Nathan Johnson 	03/31/2004

History:	

Notes:		

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)


-- Mask the SSN in Loop 2000 - Subscriber Number - REF02
-- Only updates the field if the data actually is the Person's SSN.
UPDATE REF
SET REF02_Reference_Ident = 'XXXXX' + right(REF02_Reference_Ident, 4)
FROM DataOut834REF REF
JOIN mapLoop L on L.mapLoopID = REF.mapLoopID
LEFT OUTER JOIN DataOutSingleBAFFEmployees EE on EE.MapperID = REF.PersonsMapperID
WHERE L.LoopNumber = '2000'
AND   ltrim(rtrim(replace(EE.SSN, '-', ''))) = ltrim(rtrim(REF.REF02_Reference_Ident)) 
AND   REF.mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


-- Mask the SSN in Loop 2100A - Member Name - NM109
-- Only updates the field if the data actually is the Person's (or Dependent's) SSN.
UPDATE NM1
SET NM109_ID_Code = 'XXXXX' + right(NM109_ID_Code, 4)
FROM DataOut834NM1 NM1
JOIN mapLoop L on L.mapLoopID = NM1.mapLoopID
LEFT OUTER JOIN DataOutSingleBAFFEmployees EE on EE.MapperID = NM1.PersonsMapperID
LEFT OUTER JOIN DataOutSingleBAFFDependents DE on DE.MapperID = NM1.DependentsMapperID
WHERE L.LoopNumber = '2100A'
AND 
(   ltrim(rtrim(replace(EE.SSN, '-', ''))) = ltrim(rtrim(NM1.NM109_ID_Code)) 
 or ltrim(rtrim(replace(DE.DependentSSN, '-', ''))) = ltrim(rtrim(NM1.NM109_ID_Code)) )
AND   NM1.mapJobsID = @intJobsID



IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Masking the SSN in DataOutREF'
			WHEN 2 THEN 'Error There was a Problem Masking the SSN in DataOutNM1'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
