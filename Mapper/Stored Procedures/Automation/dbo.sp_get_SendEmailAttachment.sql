Create Procedure [stage].[sp_get_SendEmailAttachment]
								(
									@intJobsID			as int,
									@bitSendEmail		as bit OUTPUT
								)

As


/******************************************************************
Purpose :	This Proc will return a bit value of 1 if we want to send
			an email with attachments, otherwise a zero

Inputs  :   
		
Returns :   None

Authors	:	Sean Macklin	Created		18-Nov-2010

History:	

Notes:		

Sample:

DECLARE		@intJobsID			int
DECLARE		@bitSendEmail		bit

SET @intJobsID = 980

EXEC sp_get_SendEmailAttachment 	@intJobsID, @bitSendEmail OUTPUT

PRINT	(@bitSendEmail)


*******************************************************************/

If Exists (Select * from mapJobsEmailTo Where mapJobsId = @intJobsID And eeEmailTypesId = 6 And Active = 1)
	Set @bitSendEmail = 1
Else
	Set @bitSendEmail = 0

Return
Go

Exec dba.StageToDBO
Go