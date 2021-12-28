Create Procedure [stage].[sp_br_eTemplate_ResetEmailBody_NewDivReport_Success]
(
	@intJobsID 	 as int,
	@emailBodyID as int
)
AS
Begin
Begin Try 
/******************************************************************
Purpose :	This Proc will reset the Email Body to the base template.
Inputs  :   @intJobsID					=	Mapper Job ID
			@emailBodyID				=	email Body ID
					
Returns :   None

Authors	:	Séamus Cunningham		08/27/2019

History:	

Notes:
*******************************************************************/

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)

Declare @varStoredProc		varchar(200) 
Declare @varLogMsg			varchar(500) 

DECLARE	@varStaticFileName			varchar(500)
DECLARE	@varStaticErrorFileName		varchar(500)
DECLARE @intDateFormat 				int

SELECT @varSPName = OBJECT_NAME(@@PROCID)

SET NOCOUNT ON

/*************************************************************************
Update Email Body to the base template
*************************************************************************/
Set @varLogMsg = 'Update Email Body to the base template' 

	UPDATE mapJobsEmailBody SET Content = '<html><head><title>Job Completion Notification </title><style>
	.b-w {font-family: Arial;background-color: #E9E9E9;width: 100%;}
	.cn {display: block !important;max-width: 600px !important;margin: 0 auto !important;clear: both !important;}
	.con {max-width: 600px;margin: 0 auto;display: block;padding: 20px;}
	.con-b {font-family: Arial;font-size: 14px;padding: 0 0 10px;color: #2E2E2E;}
	.con-w {padding: 20px;}
	.main {background-color: #fefefe;border: 1px solid #e9e9e9;border-radius: 3px;}
	.alrt {color: #fff;font-weight: 500;padding: 20px;text-align: center;border-radius: 3px 3px 0 0;font-size: 18px;background-color: #4D6173;}
	.fot {font-size: 14px;width: 100%;clear: both; padding: 20px;background-color: #D9E5EB;}
	.fot p, .fot a, .fot td {font-family: Arial;font-size: 11pt;}
	</style></head><body><table class="b-w"><tr><td></td><td class="cn" width="600"><table class="main" width="100%" cellpadding="0" cellspacing="0">
	<tr><td class="alrt">
	<strong> Job Completion Notification </strong> </br> <JOBSID>              

	<tr><td class="con-w">
	  
		<table width="100%" cellpadding="0" cellspacing="0">
		<tr><td class="con-b">
			<strong> 
			<p> Salutation, </p> 
			<p> This is to inform you that your file has been processed successfully, </br>  and is attached. </p> 
			</strong>
			
			<!––FileDropLocation––>
			
			<!––MaxDivisionNumber––>
			
			</td></tr>
		</table>
		</br>
		<table width="100%" cellpadding="0" cellspacing="0">
		<tr><td class="fot">
		Please <a href="mailto:DLCustomCRATeam@unum.com">Email us</a> if you have any questions. 
		</br></br>Thank You, <br /> 
		<b>Custom Reporting Implementation </b> <br /> 
		<br /> <a href="http://www.unum.com/">Unum</a>

		</td></tr>
		</table>
	</td></tr>
	</table></td><td></td></tr>
	</table></body></html>'

	From mapJobsEmailBody EB
	Join mapJobsEmailBodySubjectToMappings EM 
		on EB.emailBodyID = EM.emailBodyID
		and EM.mapJobsId = @intJobsID
	WHERE Active = 1 
	AND EB.emailBodyID = @emailBodyID


EXEC sp_dp_LogDataProcessorState @intJobsID, -1, 0, @varSPName, @varLogMsg 

END Try 
/********************************************************************************************** 
**********************************************************************************************/ 

Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)
 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, -1, 0, @varStoredProc, @varLogMsg 

 RAISERROR(@varMessage, 16, 1)
 
End Catch 
End
Go
DBA.StagetoDBO
GO
