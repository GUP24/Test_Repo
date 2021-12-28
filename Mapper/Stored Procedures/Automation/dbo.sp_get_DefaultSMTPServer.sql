   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_DefaultSMTPServer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_DefaultSMTPServer]
GO



CREATE PROCEDURE [dbo].[sp_get_DefaultSMTPServer]
								(
									@varSMTPVariable as varchar(80),
									@varSMTPServer   as varchar(80) OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will return the default SMTP server address for
			the Mapper environment specified

Inputs  :   
		
Returns :   None

Authors	:	Richard W Collins		Created		03/30/2007

History:	

Notes:		

Sample:

DECLARE		@varSMTPVariable	varchar(80)
DECLARE		@varSMTPServer		varchar(80)

SET @varSMTPVariable = 'SMTPServer_Development'

EXEC sp_get_DefaultSMTPServer 	@varSMTPVariable, @varSMTPServer OUTPUT


PRINT	(@varSMTPServer)

*******************************************************************/

/******************************************************************

insert into mapJobsSchedulerConfig (ConfigName, ConfigValue, ConfigDesc)
select 'SMTPServer_LocalDevelopment','mail.unum.com','SMTP Server for UPEnvironment LocalDevelopment' union
select 'SMTPServer_Development','mail.unum.com','SMTP Server for UPEnvironment Development' union
select 'SMTPServer_Developer','mail.unum.com','SMTP Server for UPEnvironment Developer' union
select 'SMTPServer_Acceptance','mail.unum.com','SMTP Server for UPEnvironment Acceptance' union
select 'SMTPServer_ReleaseTest','mail.unum.com','SMTP Server for UPEnvironment ReleaseTest' union
select 'SMTPServer_Production','mail.unum.com','SMTP Server for UPEnvironment Production'

*******************************************************************/


/********************************************

DECLARE		@varSMTPVariable	varchar(80)
DECLARE		@varSMTPServer		varchar(80)

SET @varSMTPVariable = 'SMTPServer_Development'

*********************************************/


SELECT	@varSMTPServer = [ConfigValue] 
FROM	mapJobsSchedulerConfig
WHERE	[ConfigName] = @varSMTPVariable
