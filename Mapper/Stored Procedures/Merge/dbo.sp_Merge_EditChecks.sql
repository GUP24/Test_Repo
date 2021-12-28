--EXEC DBA.StageToDBO


CREATE procedure [STAGE].[sp_Merge_EditChecks]
	(
		@intJobsID 				int							
	)
					     
						
/******************************************************************
Purpose :   Master Stored procedure for running all pre-Merge data checks
			

Inputs  :   JobID
							
Author	:	Richard W Collins 		06/30/2009	

History:	

Notes:		

Sample:

DECLARE		@intJobsID				int



SET @intJobsID = 1305

EXEC 	sp_Merge_EditChecks 	@intJobsID
								


*******************************************************************/

AS

/*

DECLARE	@intJobsID				int

SET 	@intJobsID = 1305


*/


DECLARE @varUserName 	varchar(60)
DECLARE @varError  		varchar(60)



EXEC sp_Merge_ec_DuplicationLogon_NewHire_RaiseError @intJobsID




--EXEC DBA.StageToDBO