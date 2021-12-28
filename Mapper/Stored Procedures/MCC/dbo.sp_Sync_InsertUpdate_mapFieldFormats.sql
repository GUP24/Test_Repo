CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapFieldFormats  
 (  
 @mapFieldFormatsID  int,   
 @mapFileFormatsID  int,   
 @mapTablesID   int,   
 @FieldName    varchar(100),   
 @FieldOrder    int,   
 @Length     int,   
 @PositionStart   int,   
 @Justification   char(1),   
 @FileActive    bit,   
 @TableFieldLength  int,   
 @TableActive   int,   
 @ZeroPad    int,   
 @CompareChanges   int,   
 @HeaderName    varchar(255),   
 @MinLength    int,   
 @mapRequiredID   int,   
 @mapFieldTypeID   int,   
 @mapDataElementID  int  
 )

AS  

/******************************************************************  
Purpose : This Proc will   
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Christopher Richards  $Date  
  
History:  
 G Finn 07/22/2011 - Changed to key using the unique number ([mapFieldFormatsID])  
 S Cunningham 01/05/2014 -  QC:192242 "When records already exist in the higher region, 
							they are updated for any field changes EXCEPT mapTablesID."
							This change will Include mapTablesID.
Notes:    
  
Sample:  
  
DECLARE @varValue varchar(255)  
exec  sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT  
SELECT @varValue  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
  
IF NOT EXISTS(SELECT * FROM mapFieldFormats WHERE [mapFieldFormatsID]  = @mapFieldFormatsID)  
  BEGIN  
    INSERT INTO [mapFieldFormats](  
    [mapFieldFormatsID],   
    [mapFileFormatsID],   
    [mapTablesID],  
    [FieldName],   
    [FieldOrder],   
    [Length],   
    [PositionStart],   
    [Justification],   
    [FileActive],   
    [TableFieldLength],   
    [TableActive],   
    [ZeroPad],   
    [CompareChanges],   
    [HeaderName],   
    [MinLength],   
    [mapRequiredID],   
    [mapFieldTypeID],   
    [mapDataElementID]  
    )  
    VALUES(  
    @mapFieldFormatsID  ,  
    @mapFileFormatsID  ,  
    @mapTablesID   ,  
    @FieldName    ,  
    @FieldOrder    ,  
    @Length     ,  
    @PositionStart   ,  
    @Justification   ,  
    @FileActive    ,  
    @TableFieldLength  ,  
    @TableActive   ,  
    @ZeroPad    ,  
    @CompareChanges   ,  
    @HeaderName    ,  
    @MinLength    ,  
    @mapRequiredID   ,  
    @mapFieldTypeID   ,  
    @mapDataElementID  
    )  
  END  
ELSE  
  BEGIN  
    UPDATE mapFieldFormats  
    SET  
      mapTablesID       = @mapTablesID     ,
      FieldOrder        = @FieldOrder      ,  
      Length            = @Length          ,  
      PositionStart     = @PositionStart   ,  
      Justification     = @Justification   ,  
      FileActive        = @FileActive      ,  
      TableFieldLength  = @TableFieldLength,  
      TableActive       = @TableActive     ,  
      ZeroPad           = @ZeroPad         ,  
      CompareChanges    = @CompareChanges  ,  
      HeaderName        = @HeaderName      ,  
      MinLength         = @MinLength       ,  
      mapRequiredID     = @mapRequiredID   ,  
      mapFieldTypeID    = @mapFieldTypeID  ,  
      mapDataElementID  = @mapDataElementID  
    WHERE 
      [mapFieldFormatsID] = @mapFieldFormatsID  
    AND(  
       mapTablesID       != @mapTablesID     
    OR FieldOrder        != @FieldOrder  
    OR Length            != @Length  
    OR PositionStart     != @PositionStart  
    OR Justification     != @Justification  
    OR FileActive        != @FileActive  
    OR TableFieldLength  != @TableFieldLength  
    OR TableActive       != @TableActive  
    OR ZeroPad           != @ZeroPad  
    OR CompareChanges    != @CompareChanges  
    OR ISNULL(HeaderName,'')        != ISNULL(@HeaderName,'')  
    OR ISNULL(MinLength,-99)        != ISNULL(@MinLength,-99)  
    OR ISNULL(mapRequiredID,-99)    != ISNULL(@mapRequiredID,-99)  
    OR ISNULL(mapFieldTypeID,-99)   != ISNULL(@mapFieldTypeID,-99)  
    OR ISNULL(mapDataElementID,-99) != ISNULL(@mapDataElementID,-99)  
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
   WHEN 1 THEN 'Error There was with mapFieldFormatsID = ' + Cast(@mapFieldFormatsID as varchar)  
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN

go
dba.stagetodbo
go
