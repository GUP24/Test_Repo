CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_Loop_2310  
        (  
        @intClientID  as int,  
        @intJobID    as int,  
        @intJobRunLogID  as int,  
        @intTestMode   as int  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This procedure will perform track changes for Loop 2310 from current data & archived data  
  
Inputs  :   ClientID  
   JobID  
   JobRunLogID  
   TestMode  
    
Returns :   None  
  
Authors : Bobby Viall   10/13/2010  
  
History : Bobby Viall   09/27/2011  
     - Tightened the joins by adding OptionBAFFCode  
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @varStoredProc varchar(200)  
DECLARE @varLogMsg  varchar(500)  
  
DECLARE @intSegmentID int  
  
  
-- LX Segment (252) - Provider Information  
SET @varLogMsg = 'LX Segment (252) - Provider Information'  
  
SET @intSegmentID = 252  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,  
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
-- NM1 Segment (253) - Provider Name  
SET @varLogMsg = 'NM1 Segment (253) - Provider Name'  
  
SET @intSegmentID = 253  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
-- N4 Segment (254) - Provider City, State, ZIP Code  
SET @varLogMsg = 'N4 Segment (254) - Provider City, State, ZIP Code'  
  
SET @intSegmentID = 254  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
-- PER Segment (255) - Provider Communications Numbers  
SET @varLogMsg = 'PER Segment (255) - Provider Communications Numbers'  
  
SET @intSegmentID = 255  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
-- PLA Segment (256) - PCP Change Reason  
SET @varLogMsg = 'PLA Segment (256) - PCP Change Reason'  
  
SET @intSegmentID = 256  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
-- Error the Provider LX record if no Provider NM1 record exists  
SET @varLogMsg = 'Error the Provider LX record if no Provider NM1 record exists'  
  
UPDATE DO  
SET  IncludeInFile  = 99  
FROM DataIO834LX DO  
LEFT JOIN DataIO834NM1 DO1  
 ON DO.mapJobID   = DO1.mapJobID  
 AND DO.MemberID   = DO1.MemberID  
 AND DO.LoopRepeatCount = DO1.LoopRepeatCount  
 AND DO.mapSegmentID  = 252  
 AND DO1.mapSegmentID = 253  
WHERE DO.mapJobID   = @intJobID  
 AND DO1.mapJobID  IS NULL  
  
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
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
