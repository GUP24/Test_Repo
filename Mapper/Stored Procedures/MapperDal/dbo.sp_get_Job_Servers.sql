CREATE PROCEDURE [stage].[sp_get_Job_Servers]  
  
AS  
  
/******************************************************************  
Purpose : This Proc will get a list of jobs  
  
Inputs :  
  
Returns :  
  
Authors : Jeremy Gannaway 07/20/2013
  
History :  
  
Notes :  
  
*******************************************************************/  
  
SELECT *
FROM mapServerAddresses
WHERE mapServerAddressTypeID NOT IN (2,5,6)

RETURN  
  
GO

EXEC DBA.StageToDbo

GO
