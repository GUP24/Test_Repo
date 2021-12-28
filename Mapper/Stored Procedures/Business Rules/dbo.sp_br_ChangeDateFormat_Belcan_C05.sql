   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_ChangeDateFormat_Belcan_C05]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_ChangeDateFormat_Belcan_C05]
GO



CREATE PROCEDURE [dbo].[sp_br_ChangeDateFormat_Belcan_C05]
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			08/07/2006

History:	

Notes:		

Sample:

exec 	sp_br_ChangeDateFormat_Belcan_C05	26,	261
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
DECLARE	@intEmployersID	int,
		@intJobsID		int
		
SELECT	@intEmployersID	=	26,
		@intJobsID		=	261
*/

EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  					10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',   10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate', 10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  10  

EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',    '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  '-', ''  


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

