/**********************************************************************************************************************************************  
  --ProcedureName : stp_S_GetEmployersLocation  
   -- Purpose : This stored procedure returns a Employers Location
   -- Notes : { special notes like Spec--ID \ Request ID\TD# for this procedure }  
   -- Created By :  Niraj  
   -- Created On :  02/16/2010  
   
   -- Modifications:  
    
  Date   Name   Description  
 { date modified} { developer name} { description of the modification, include TD#\spec ID if any}  
   
 **********************************************************************************************************************************************/  
  
/****** Object:  StoredProcedure [stage].[stp_S_GetEmployersLocation]    Script Date: 02/16/2010 01:36:09 ******/  
 CREATE PROCEDURE [stage].[stp_S_GetEmployersLocation]  
  @EmployersLocationID int  
 AS  
   
 BEGIN  
  SET NOCOUNT ON  
   
	SELECT * FROM EmployersLocation 
	WHERE EmployersLocationID =@EmployersLocationID 
 END 

