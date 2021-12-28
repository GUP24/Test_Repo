create PROCEDURE stage.sp_DeleteAndInsert_mapJobDataConfig_MapperBE_XML      
(   @MapJobID int, @MapJobDataConfigDetailID int, @XMLParms xml        
)     
AS      
     
      
/******************************************************************      
Purpose : This Proc will delete and insert records into mapJobDataConfig from Mapper BE and return the newmapJobDataConfigID 
      
Returns :   newmapJobDataConfigID (required to insert records into higher regions      
      
Authors :	Larry Huse 2/14/18
      
History:	

Notes:        
      
Sample:  
     
      
*******************************************************************/      
      
      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
BEGIN TRY      
      

select t1.rows.value('MapJobDataConfigID[1]', 'int') MapJobDataConfigID,
	t1.rows.value('MapClientID[1]', 'int') MapClientID,
	t1.rows.value('MapJobID[1]', 'int') MapJobID,
	t1.rows.value('MapJobDataConfigDetailID[1]', 'int') MapJobDataConfigDetailID,
	t1.rows.value('ActiveConfiguration[1]', 'bit') ActiveConfiguration,
	t1.rows.value('Field1[1]','varchar(255)') Field1,
	t1.rows.value('Field2[1]','varchar(255)') Field2,
	t1.rows.value('Field3[1]','varchar(255)') Field3,
	t1.rows.value('Field4[1]','varchar(255)') Field4,
	t1.rows.value('Field5[1]','varchar(255)') Field5,
	t1.rows.value('Field6[1]','varchar(255)') Field6,
	t1.rows.value('Field7[1]','varchar(255)') Field7,
	t1.rows.value('Field8[1]','varchar(255)') Field8,
	t1.rows.value('Field9[1]','varchar(255)') Field9,
	t1.rows.value('Field10[1]','varchar(255)') Field10,
	t1.rows.value('Field11[1]','varchar(255)') Field11,
	t1.rows.value('Field12[1]','varchar(255)') Field12,
	t1.rows.value('Field13[1]','varchar(255)') Field13,
	t1.rows.value('Field14[1]','varchar(255)') Field14,
	t1.rows.value('Field15[1]','varchar(255)') Field15,
	t1.rows.value('Field16[1]','varchar(255)') Field16,
	t1.rows.value('Field17[1]','varchar(255)') Field17,
	t1.rows.value('Field18[1]','varchar(255)') Field18,
	t1.rows.value('Field19[1]','varchar(255)') Field19,
	t1.rows.value('Field20[1]','varchar(255)') Field20,
	t1.rows.value('Field21[1]','varchar(255)') Field21,
	t1.rows.value('Field22[1]','varchar(255)') Field22,
	t1.rows.value('Field23[1]','varchar(255)') Field23,
	t1.rows.value('Field24[1]','varchar(255)') Field24,
	t1.rows.value('Field25[1]','varchar(255)') Field25,
	t1.rows.value('Field26[1]','varchar(255)') Field26,
	t1.rows.value('Field27[1]','varchar(255)') Field27,
	t1.rows.value('Field28[1]','varchar(255)') Field28,
	t1.rows.value('Field29[1]','varchar(255)') Field29,
	t1.rows.value('Field30[1]','varchar(255)') Field30,
	t1.rows.value('BenefitID[1]','varchar(50)') BenefitID,
	t1.rows.value('PlanID[1]','varchar(50)') PlanID,
	t1.rows.value('TierID[1]','varchar(50)') TierID,
	t1.rows.value('CoverageBeginDate[1]','datetime') CoverageBeginDate,
	t1.rows.value('CoverageEndDate[1]','datetime') CoverageEndDate,
	t1.rows.value('DataChangeDate[1]','datetime') DataChangeDate,
	t1.rows.value('AuditLogonID[1]','varchar(50)') AuditLogonID
into #XmlResults
from @XmlParms.nodes('/ArrayOfJobDataConfig/JobDataConfig') t1 (rows )

delete
from mapJobDataConfig
where mapJobDataConfig.mapJobID = @MapJobID
and mapJobDataConfigDetailID = @MapJobDataConfigDetailID

INSERT INTO [mapJobDataConfig]      
      ([mapJobDataConfigID]
	  ,[mapClientID]      
      ,[mapJobID]   
      ,[mapJobDataConfigDetailID]     
      ,[ActiveConfiguration]     
      ,[Field1]  
      ,[Field2]  
      ,[Field3]  
      ,[Field4]  
      ,[Field5]  
      ,[Field6]  
      ,[Field7]  
      ,[Field8]  
      ,[Field9]  
      ,[Field10]  
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
	,[Field24]
	,[Field25]
	,[Field26]
	,[Field27]
	,[Field28]
	,[Field29]
	,[Field30]
      ,[BenefitID]      
      ,[PlanID]      
      ,[TierID]      
      ,[CoverageBeginDate]      
      ,[CoverageEndDate]  
      ,[DataChangeDate]      
      ,[AuditLogonID])     
select [mapJobDataConfigID]
	  ,[mapClientID]      
      ,[mapJobID]   
      ,[mapJobDataConfigDetailID]     
      ,[ActiveConfiguration]     
      ,[Field1]  
      ,[Field2]  
      ,[Field3]  
      ,[Field4]  
      ,[Field5]  
      ,[Field6]  
      ,[Field7]  
      ,[Field8]  
      ,[Field9]  
      ,[Field10]  
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
	,[Field24]
	,[Field25]
	,[Field26]
	,[Field27]
	,[Field28]
	,[Field29]
	,[Field30]
      ,[BenefitID]      
      ,[PlanID]      
      ,[TierID]      
      ,[CoverageBeginDate]      
      ,[CoverageEndDate]  
      ,[DataChangeDate]      
      ,[AuditLogonID]
from #XmlResults


      
END TRY      
      
BEGIN CATCH      
      
 --Get the SP Name      
 SELECT @varSPName = OBJECT_NAME(@@PROCID)      
      
 -- Store the Error Message in the var      
 SELECT @varMessage = @varSPName + ':' + ERROR_MESSAGE()      
       
 RAISERROR(@varMessage, 16, 1)      
      
 END CATCH;      

go
dba.stagetodbo
go
