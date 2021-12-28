CREATE procedure stage.sp_Merge_ec_DuplicationLogon_NewHire_RaiseError
	(
		@intJobsID 				int							
	)
					     
						
/******************************************************************
Purpose :   Raise an error whenever a value other than 0 is found in the BASentinel Registry Key
			

Inputs  :   JobID
							
Author	:	Richard W Collins 		06/29/2009	

History:	

Notes:		

Sample:

DECLARE	@intJobsID				int



SET @intJobsID = 1305

EXEC 	sp_Merge_ec_DuplicationLogon_NewHire_RaiseError 	@intJobsID
								


*******************************************************************/

AS

/*

DECLARE	@intJobsID				int

SET 	@intJobsID = 1305


*/


DECLARE @varUserName 	varchar(60)
DECLARE @varError  		varchar(60)



IF(EXISTS(SELECT * FROM camLogonInc cl INNER JOIN incLogonSync ls on cl.username = ls.username and ls.ChangeFlag = 'I'))
BEGIN

	SELECT 	@varUserName = cl.UserName
	FROM 	camLogonInc cl 
			INNER JOIN incLogonSync ls 
				ON 	cl.username 	= 	ls.username 
				AND	ls.ChangeFlag 	= 	'I'
	
	SET @varError = 'sp_Merge_ec_DuplicationLogon_NewHire - UserName = ' + @varUserName
	
	RAISERROR(@varError,16,1)

END





--EXEC DBA.StageToDBO

go
dba.stagetodbo
go
