create procedure stage.sp_Util_AddLinkedServer_WithReturn(
										@intEmployersID 	as  int, 
										@intJobsID 			as int,
										@varLSPrefix		as varchar(255) OUTPUT
										)



AS

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int


/******************************************************************
Purpose :   	This Proc will 

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		$Date

History:	

Notes:		
				
*******************************************************************/

exec sp_Util_AddLinkServer  	@intJobsID, 
								DEFAULT, 
								@varLSServerName 		OUTPUT, 
								@varLSDatabaseName 		OUTPUT, 
								@intLSCurrentDatabase 	OUTPUT, 
								@intLSServerAddressesID OUTPUT


IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	

RETURN


go
dba.stagetodbo
go
