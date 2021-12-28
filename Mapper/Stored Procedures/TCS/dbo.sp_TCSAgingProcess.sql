CREATE Procedure stage.sp_TCSAgingProcess      

/*                            
Purpose:  This proc will select the aged TCS customers.                            
Returns:  None                            
Authors:  J Buckley 05/01/2013                            
History:  J Buckley 06/07/2013 modified to select customer basedon Extractdate being more than      
   one month odl.
            Jay 7/9/2021 replacing ClmOffice with FieldOffice TASK0448119
            Jay 7/22/2021 added Insert into DataIOGeneric_1 to replace SSRS report
                    with the FileCreator step TASK0448119
                                                                                                                                   
Notes:                            
                                                                                                                                      
*/                    
As                                                                                                                                  
                                                                                                                                   
BEGIN TRY                                                                                                                                      
                                                                                                                                
DECLARE @varMessage VARCHAR(255)                                                                                           
DECLARE @varSPName VARCHAR(255)                                                                                                                          
                                                                                                                                 
DECLARE @runDate datetime                            
declare @BegDate datetime                             
                              
Set @runDate = getdate()                                      
Set @BegDate = DATEADD(m,-1,@rundate)                             
                            
                            
---Select ISNULL(A.ClmOffice,'') as 'ClmOffice',  
Select ISNULL(A.FieldOffice,'') as 'FieldOffice',                            
      A.CustomerNumber,                            
      A.CustomerName,                            
      ISNULL(A.InternalEmailAddress,'') as 'InternalEmailAddress',                            
      ISNULL(A.ExternalEmailAddress,'') as 'ExternalEmailAddress',                             
      ISNULL(B.ExtractDate,'') as 'ExtractDate',                                
      ISNULL(Convert(VARCHAR,B.[time_stamp],21),'') as 'time_stamp'                             
                                 
from mapTCSCustomerConfig A                            
                            
      LEFT Join (                            
            Select TCSCustomerNumber,                            
                           ExtractDate,                            
                           ROW_NUMBER() OVER (PARTITION BY TCSCustomerNumber ORDER BY LoadEndTime DESC) AS LoadOrder,                            
                           LoadEndTime AS time_stamp                            
                   From mapTCSAuditLog                            
            ) b                            
                  On b.TCSCustomerNumber = a.CustomerNumber AND B.LoadOrder=1                            
                                    
    
Where A.TCSActiveDate is not NULL                            
  and (A.TCSEffectiveDate < @rundate or A.TCSEffectiveDate is NULL)                            
  and (A.TCSTermDate is NULL or A.TCSTermDate > @rundate)                            
  ---and (B.time_stamp < @BegDate or time_stamp is NULL)         --- Jay changed 6/7/13          
  ---and (LEFT(B.ExtractDate, 10) < LEFT(@BegDate,10) or B.ExtractDate is NULL)  --- Jay changed 6/7/13           
  and (LEFT(B.ExtractDate, 10) < CONVERT(varchar(10), @BegDate, 21) or B.ExtractDate is NULL)---Jay corrected 7/1/13  
---order by A.clmoffice, A.CustomerNumber                             
order by A.Fieldoffice, A.CustomerNumber

/**************** Insert data into DataIOGeneric_1 for FileCreator step in job *************/
Delete DataIOGeneric_1
Where mapJobID = 2959

Insert into DataIOGeneric_1 (mapDataChangeDate, mapJobID, mapJobRunLogID, mapDirectionFlag, mapSystemID, mapClientID,
								Field1, Field2, Field3, Field4, Field5)
Select GetDate(),
		2959,
		1,
		1,
		1,
		60000,
		ISNULL(A.FieldOffice,''),                            
		A.CustomerNumber,                            
		A.CustomerName,                            
		ISNULL(B.ExtractDate,''),                                
		ISNULL(Convert(VARCHAR,B.[time_stamp],21),'')                             
                                 
from mapTCSCustomerConfig A                            
                            
      LEFT Join (                            
            Select TCSCustomerNumber,                            
                           ExtractDate,                            
                           ROW_NUMBER() OVER (PARTITION BY TCSCustomerNumber ORDER BY LoadEndTime DESC) AS LoadOrder,                            
                           LoadEndTime AS time_stamp                            
                   From mapTCSAuditLog                            
            ) b                            
                  On b.TCSCustomerNumber = a.CustomerNumber AND B.LoadOrder=1                            
                                    
    
Where A.TCSActiveDate is not NULL                            
  and (A.TCSEffectiveDate < @rundate or A.TCSEffectiveDate is NULL)                            
  and (A.TCSTermDate is NULL or A.TCSTermDate > @rundate)                            
    
  and (LEFT(B.ExtractDate, 10) < CONVERT(varchar(10), @BegDate, 21) or B.ExtractDate is NULL)
order by A.Fieldoffice, A.CustomerNumber
                              
/*****************************END*********************************************/                           
                                                 
END TRY                       
                                
BEGIN CATCH                                                                                                          
 --Get the SP Name                                                  
 SELECT @varSPName = OBJECT_NAME(@@PROCID)                                                                                       -- Store the Error Message in the var                             
 SELECT @varMessage = 'Error Number is' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is ' +                                                                                                                       
 ERROR_MESSAGE() + ';Error At Line' + Cast(ERROR_LINE()  as varchar)                                                                                                
 --This will Raise the Error with the SP Name  Error Message Set Above                                                                                                                                            
 SET @varMessage = @varSPName + '  ' + ISNULL(@varMessage,'')                                                                                                                                       
 RAISERROR(@varMessage, 16, 1)                                                                                                                                            
END CATCH

go
dba.stagetodbo
go
