  
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_ICW_Conexis_COBRA_PlanNames]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_ICW_Conexis_COBRA_PlanNames]
GO


CREATE procedure [dbo].[sp_br_ICW_Conexis_COBRA_PlanNames] 
		(
           @intJobsID int,  
           @varTableName varchar(255),  
           @varFieldName varchar(255),  
           @varProductBAFFCodeFieldName varchar(255),
           @varOptionBAFFCodeFieldName varchar(255),
           @intPrintSQLOnly int = 0
         )  
        

/******************************************************************
Purpose :	This Proc will run Conversions for the BAFF Product and Option fields
			to product Plan Names
			

Inputs  :   JobID -- JobsID
			TableName  -- DataOut Table name
			FieldName  -- Field Name in DO table containing OrgField5 to convert
			PrintSQLOnly - 0 execute, 1 print only
		
Returns :   None

Authors	:	Richard W Collins		09/18/2007	TD#2424 (BAEDI) and ITG #62383

History:	

Notes:		

Sample:

DECLARE	@intJobsID						int
DECLARE	@varTableName					varchar(255)
DECLARE	@varFieldName					varchar(255)
DECLARE	@varProductBAFFCodeFieldName	varchar(255)
DECLARE	@varOptionBAFFCodeFieldName		varchar(255)
DECLARE	@intPrintSQLOnly				int

SET 	@intJobsID						= 1080
SET		@varTableName 					= 'DataOutICWC13ConexisCOBRA'
SET		@varFieldName 					= 'PLAN_COV_CODE1'
SET		@varProductBAFFCodeFieldName 	= 'ProductBAFFCode1'
SET		@varOptionBAFFCodeFieldName		= 'OptionBAFFCode1'
SET		@intPrintSQLOnly				= 1


EXEC 	[dbo].[sp_br_ICW_Conexis_COBRA_PlanNames]	@intJobsID, 
													@varTableName,
													@varFieldName,
													@varProductBAFFCodeFieldName,
													@varOptionBAFFCodeFieldName,
													@intPrintSQLOnly
*******************************************************************/ 
  
AS  
  
  
DECLARE @varSQL  varchar(2000)  
  
SET NOCOUNT ON  
   
  
SET @varSQL = 'UPDATE DO ' + 
  ' SET [' + @varFieldName + '] = c.[PlanName] ' +
  ' FROM [' + @varTableName + '] DO
  	Inner JOIN  carICWConexisCOBRAPlanNames c 
  		ON c.[mapJobsID] = DO.[mapJobsID] 
  		AND c.[ProductBAFFCode] = DO.[' + @varProductBAFFCodeFieldName + ']
  		AND c.[OptionBAFFCode] = DO.[' + @varOptionBAFFCodeFieldName + ']
   WHERE DO.[mapJobsID] = ' + CAST(@intJobsID as varchar) 
     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)  
  
  
