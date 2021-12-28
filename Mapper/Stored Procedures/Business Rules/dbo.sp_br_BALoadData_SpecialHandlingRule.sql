--EXEC DBA.StageToDBO


CREATE PROCEDURE [STAGE].[sp_br_BALoadData_SpecialHandlingRule] 
		(
           @intJobsID int,  
           @varRuleName varchar(255) OUTPUT
         )  
        

/******************************************************************
Purpose :	This Proc will determine if a special handling rule needs to be applied
			in the BALoadData object special rule coding section
			

Inputs  :   JobID -- JobsID
					
Returns :   RuleName - Name of rule to apply (if any)

Authors	:	Richard W Collins		03/13/2009	TD#3421 (BAEDI)

History:	

Notes:		

Sample:

DECLARE	@intJobsID			int
DECLARE	@varRuleName		varchar(255)

SET 	@intJobsID			= 1300



EXEC 	[dbo].[sp_br_BALoadData_SpecialHandlingRule]	@intJobsID, @varRuleName OUTPUT
											
PRINT @varRuleName							
*******************************************************************/ 
  
AS  
  
  
 
SET NOCOUNT ON  

DECLARE @intEmployersID 		as int


SELECT	@intEmployersID = mapEmployersID
FROM	mapJobs
WHERE	mapJobsID = @intJobsID


EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'BALoadData_SpecialHandlingRule',
							@varRuleName OUTPUT

SET @varRuleName = ISNULL(@varRuleName,'')




  
  
