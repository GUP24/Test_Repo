   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_GetAdminLevel]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_GetAdminLevel]
GO



CREATE PROCEDURE [dbo].[sp_mcc_GetAdminLevel]
						(
						@intmccLoginID				as int,
						@intAdminLevel				as int OUTPUT

						)


AS


/******************************************************************
Purpose :	This Proc will return the admin level for a given User
			
		

Inputs  :   mccLoginID

Outputs :   AdminLevel
		
Returns :   None

Authors	:	Richard W Collins		12/06/2007		ITG #

History:	
		
		
Notes:		

Sample:


DECLARE @intmccLoginID as int
DECLARE @intAdminLevel as int


SET @intmccLoginID = xx
SET @intAdminLevel = xx


EXEC 	sp_mcc_GetAdminLevel  	@intmccLoginID,
														@intAdminLevel OUTPUT

PRINT @intAdminLevel
										
******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL as varchar(8000)
/*

DECLARE @intmccLoginID as int
DECLARE @intAdminLevel as int

SET @intmccLoginID = xx



*/


SET NOCOUNT ON


SELECT	@intAdminLevel = AdminLevel
FROM	mccLogin
WHERE	mccLoginID = @intmccLoginID
	
	
		

SET NOCOUNT OFF





GO

