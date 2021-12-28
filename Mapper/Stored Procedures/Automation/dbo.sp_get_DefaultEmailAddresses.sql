   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_DefaultEmailAddresses]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_DefaultEmailAddresses]
GO



CREATE PROCEDURE [dbo].[sp_get_DefaultEmailAddresses]
								(
									@intJobsID			as int
								)

AS


/******************************************************************
Purpose :	This Proc will return all email addresses to be used for job notification
			regardless of eeEmailTypesID

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		03/30/2007

History:	

Notes:		

Sample:

DECLARE		@intJobsID			int
DECLARE		@bitSendEmail		bit

SET @intJobsID = 980

EXEC sp_get_SendSuccessEmail 	@intJobsID, @bitSendEmail OUTPUT


PRINT	(@bitSendEmail)


*******************************************************************/


/********************************************
DECLARE		@intJobsID			int



SET @intJobsID = 980
*********************************************/


SELECT	[ConfigValue] as DefaultEmail
FROM	mapJobsSchedulerConfig
WHERE	[ConfigName] = 'DefaultEmail'
