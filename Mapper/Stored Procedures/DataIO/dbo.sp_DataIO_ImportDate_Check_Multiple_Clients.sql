create procedure stage.sp_DataIO_ImportDate_Check_Multiple_Clients      
       (        
        @intClientID int,        
        @intJobID  int        
       )        
        
        
AS        
        
        
/******************************************************************        
Purpose : This Proc will check the number of days old the BSwift Data is.      
    If there is an entry named 'Max_BSwift_AgeInDays' in the Job Registry then the SP will raise an error if the import date is greater than this .        
        
Inputs  :   ClientID        
			JobID        
        
Returns :   None        
        
Authors :	Bobby Viall   01/13/2012        
        
History	:         
        
Notes	:        
        
*******************************************************************/        
        
DECLARE @varMessage  varchar(2000)        
DECLARE @varSPName  varchar(100)        
DECLARE @varLogMsg  varchar(255)        
      
DECLARE @vcRegValue   varchar(255)        
DECLARE @BSwiftAgeInDays int        
        
        
BEGIN TRY
	-- Get the registry key value for 'Max_BSwift_AgeInDays'      
	EXEC sp_mapGetDBRegValue @intClientID,         
		   @intJobID,         
		   'Max_BSwift_AgeInDays',        
		   @vcRegValue OUTPUT        
	               
	IF(@vcRegValue IS NOT NULL)        
		BEGIN        
			DECLARE @intMapClientID int, @recordCount int, @recordPosition int
			CREATE TABLE #tmpClient(recordPosition int identity(1,1), intMapClientID int)

			INSERT INTO #tmpClient(intMapClientID)
				SELECT DISTINCT mapClientID 
				FROM	mapJobDataConfig 
				WHERE	mapJobID			= @intJobID
					AND	ActiveConfiguration	= 1

			SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tmpClient
		    
		    WHILE (@recordPosition <= @recordCount)
				BEGIN
					SELECT	@intMapClientID = intMapClientID 
					FROM	#tmpClient
					WHERE	recordPosition	= @recordPosition
					
					SET @BSwiftAgeInDays = (Select DISTINCT DATEDIFF(dd,DateImported,GetDate()) FROM BSwiftMember WHERE mapClientId = @intMapClientID)
					      
					IF @BSwiftAgeInDays > Cast(@vcRegValue AS INT)       
						BEGIN      
							SET @varMessage ='The Import Date for the BSwift Data (' + CAST(@BSwiftAgeInDays as varchar) + ' days) is greater than the allowed maximum (' + @vcRegValue + ' days). '       
							RAISERROR(@varMessage , 16, 1)        
						END
     
					IF @BSwiftAgeInDays IS NULL      
						BEGIN      
							SET @varMessage ='There is no BSwift Data Found for this client: ' + CAST(@intMapClientID as varchar)     
							RAISERROR(@varMessage , 16, 1)
						END
					
					SET	@recordPosition = @recordPosition + 1
				END
				
			DROP TABLE #tmpClient
		END 
      
END TRY  



BEGIN CATCH
	 --Get the SP Name        
	SELECT @varSPName = object_name(@@procid)        
	SELECT @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()      
	RAISERROR(@varMessage, 16, 1)        
        
END CATCH; 


go
dba.stagetodbo
go
