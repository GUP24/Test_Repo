CREATE PROCEDURE [stage].[sp_RemoveRecord_mapJobDataConfig_MapperBE_XML]          
(              
     @XMLParms xml               
)         
AS               
          
/******************************************************************          
Purpose : This Proc will delete a record from the mapJobDataConfig through Mapper Business Edition    
          
Returns :   None          
          
Authors : Larry Huse 2/14/18    
    
History: 
         
Notes:            
          
Sample:  exec sp_RemoveRecord_mapJobDataConfig_MapperBE 6      
         
          
*******************************************************************/          
          
          
DECLARE @varMessage  varchar(255)          
DECLARE @varSPName  varchar(50)          
          
BEGIN TRY          
     
	 /*
	 <ArrayOfInt>
  <int>124414</int>
  <int>124415</int>
  <int>124416</int>
</ArrayOfInt> 
	 */
	      

		  
select t1.rows.value('.', 'int') DeletionID
into #XmlResults
from @XmlParms.nodes('/ArrayOfInt/int') t1 (rows )


DELETE     
FROM mapJobDataConfig    
WHERE exists (select *
				from #XmlResults
				where #XmlResults.DeletionID = mapJobDataConfigID)

    
END TRY          
          
BEGIN CATCH          
          
 --Get the SP Name          
 SELECT @varSPName = object_name(@@PROCID)          
          
 -- Store the Error Message in the var          
 SELECT @varMessage = @varSPName + ':' + ERROR_MESSAGE()          
           
 RAISERROR(@varMessage, 16, 1)          
          
 END CATCH; 

go

dba.stagetodbo
go
