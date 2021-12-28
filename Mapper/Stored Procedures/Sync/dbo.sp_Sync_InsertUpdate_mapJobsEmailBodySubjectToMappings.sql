CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsEmailBodySubjectToMappings    
(      
	@mapJobsEmailMappingsID int,    
	@mapJobsId int,    
	@eeEmailTypesID smallint,    
	@emailSubjectID int,    
	@emailBodyID int,    
	@emailFromID int    
)      
      
AS      
      
/******************************************************************      
Purpose : This Proc will be used to Sync JobsEmailBodySubjectToMappings       
      
Inputs  :   EmployersID      
   JobID      
        
Returns :   None      
      
Authors : Patrick Killalea 13/Jan/2012    
      
History:	Jeremy Gannaway		02/05/2012
			-Removed insertion of the identity column mapJobsEmailMappingsID
			 and added the update condition of a row already exists
      
Notes:        
      
Sample:      
      
DECLARE @varValue varchar(255)      
      
exec  sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT      
      
SELECT @varValue      
      
*******************************************************************/      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
IF EXISTS(SELECT mapJobsEmailMappingsID FROM mapJobsEmailBodySubjectToMappings WHERE mapJobsID = @mapJobsId AND eeEmailTypesID = @eeEmailTypesID)
BEGIN	--Update
	UPDATE mapJobsEmailBodySubjectToMappings
	SET emailSubjectID = @eeEmailTypesID,
		emailBodyID = @emailBodyID,
		emailFromID = @emailFromID
	WHERE mapJobsID = @mapJobsId 
		AND eeEmailTypesID = @eeEmailTypesID
END
ELSE	--Insert
BEGIN
	INSERT INTO mapJobsEmailBodySubjectToMappings(
		 [mapJobsId],    
		 [eeEmailTypesID],    
		 [emailSubjectID],    
		 [emailBodyID],    
		 [emailFromID]    
	)      
	VALUES(      
		 @mapJobsId,    
		 @eeEmailTypesID,    
		 @emailSubjectID,    
		 @emailBodyID,    
		 @emailFromID        
	) 
END

IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
      
  GOTO ERRORHANDLER      
 END      
      
RETURN      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'      
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'      
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
