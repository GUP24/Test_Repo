create PROCEDURE stage.sp_get_BenefitFocus_iMax_EOI_Xml ( @intJobID int ) AS   
                                        
/*************************************************************************                                          
                                        
Purpose : Returns XML data in the iMax format for VB Hosting                                          
Inputs :                                          
Returns :                                          
Created : Richard W Collins		QC #201977                                       
History :                                          
                                        
**************************************************************************                                          
EXEC sp_get_BenefitFocus_iMax_EOI_Xml 4230
*************************************************************************/                                           
                                        
DECLARE @varMessage varchar(255)                                         
DECLARE @varSPName varchar(50)                                         
DECLARE @intSenderID int = 1                                         
DECLARE @x xml                                           
                                      
BEGIN TRY                                         

	Update Sponsor
		Set mapErrorCode = 99
	From DataIOiMaxSenderV2 Sender
	Inner Join DataIOGenericiMax Sponsor
		On	Sponsor.mapJobID = @intJobID
		AND Sponsor.KeyField2 = Sender.SenderId
		AND Sponsor.mapRecordType = 'Spon'
		AND Sponsor.mapErrorCode IS NULL
	Left Join DataIOGenericiMax Cont
		On	Cont.mapJobID = @intJobID
		AND Cont.KeyField1 = Sponsor.KeyField1
		AND Cont.mapRecordType = 'Con'
		AND Cont.mapErrorCode IS NULL
		AND Cont.mapActionCode IS NOT NULL
	Left Join DataIOGenericiMax Member
		On	Member.mapJobID = @intJobID
		AND Member.KeyField2 = Cont.KeyField3
		AND Member.mapRecordType = 'Mem'
		AND Member.mapErrorCode IS NULL
		AND Member.mapActionCode IS NOT NULL
	Where	Sender.mapJobID = @intJobID 
		AND Sender.mapErrorCode IS NULL
		And Member.mapJobID Is Null

  SET @x =                               
(--iMax                              
 SELECT                              
  (--FileMetaData                               
   SELECT                               
    FileVersion AS 'eoi.FileVersion',                              
    REPLACE(CONVERT(VARCHAR(8),GETDATE(),5),'-','') + REPLACE(CONVERT(VARCHAR(6),GETDATE(),8),':','') AS 'eoi.FileID',                            
    SponsorCount AS 'eoi.SponsorCount',                              
    ContractCount AS 'eoi.ContractCount',                              
    SenderID AS 'eoi.SenderID',                              
    ReceiverID AS 'eoi.ReceiverID',         
    SponsorCarrierID AS 'eoi.SponsorCarrierId',                            
    UsageInd AS 'eoi.UsageInd'                                  

   FROM DataIOiMaxFileMetaData                              
   WHERE mapJobID = @intJobID AND mapDirectionFlag = '0'                            
   FOR XML PATH('eoi.FileMetaData'), TYPE                              
  ),                              
  (--Sender                              
   SELECT                              
    InsurerName AS 'eoi.InsurerName',                              
    (--Sponsors                              
     SELECT                                     
      (--Sponsor                              
       SELECT                               
        Sponsor.Field11 AS 'eoi.Name',                              
        Sponsor.KeyField1 AS 'eoi.GroupIdentifier',
        (--Contracts                              
         SELECT                               
         
          (--Contract                              
           SELECT                                           
            LTRIM(RTRIM(Field4)) AS 'eoi.SubscriberID',
            (--Member                              
             SELECT                            
              Field12 AS 'eoi.FirstName',                          
              Field13 AS 'eoi.MiddleName',                             
              Field14 AS 'eoi.LastName',                                                           
              Field22 AS 'eoi.SSN',                              
              Field24 AS 'eoi.PersonType',                          
              Field25 AS 'eoi.BirthDate',                             
              (--Benefits                              
               SELECT                              
                (--Benefit                              
                 SELECT                              
                  Field3 AS [@BenefitType],                                                 
                  Field7 AS 'eoi.ProductID',               
                  Field8 AS 'eoi.ApprovalInd',                              
                  Field9 AS 'eoi.CoverageAmount',                              
                  Field13 AS 'eoi.CoverageEffectiveDate',                     
                  Field12 AS 'eoi.AdjustedEffectiveDate'                           
                 FROM DataIOGenericiMax Benefit                              
                 WHERE mapJobID = @intJobID                              
                  AND Benefit.KeyField1 = Member.KeyField1  
                  AND Benefit.mapRecordType = 'Ben'
                  AND mapErrorCode IS NULL          
                  AND mapActionCode IS NOT NULL
                 ORDER BY mapActionCode ASC                            
                 FOR XML PATH('eoi.Benefit'), TYPE                              
                )                              
               FOR XML PATH('eoi.Benefits'), TYPE                              
              )     
            
             FROM DataIOGenericiMax Member                              
             WHERE Member.mapJobID = @intJobID                              
              AND Member.KeyField2 = Cont.KeyField3  
              AND Member.mapRecordType = 'Mem'
              AND mapErrorCode IS NULL
              AND mapActionCode IS NOT NULL
             FOR XML PATH('eoi.Member'), TYPE                              
           )          
           
           FROM DataIOGenericiMax Cont                          
           WHERE Cont.mapJobID = @intJobID                              
            AND Cont.KeyField1 = Sponsor.KeyField1
            AND Cont.mapRecordType = 'Con'
            AND Cont.mapErrorCode IS NULL        
            AND Cont.mapActionCode IS NOT NULL
           FOR XML PATH('eoi.Contract'), TYPE                              
           
          )   
          
         FOR XML PATH('eoi.Contracts'), TYPE                              
        )  
   
                       

       FROM DataIOGenericiMax Sponsor                              
       WHERE Sponsor.mapJobID = @intJobID                              
       AND Sponsor.KeyField2 = Sender.SenderId   
       AND Sponsor.mapRecordType = 'Spon'
       AND mapErrorCode IS NULL                              
       FOR XML PATH('eoi.Sponsor'), TYPE                              
      )                              
     FOR XML PATH('eoi.Sponsors'), TYPE                              
    )                              
   FROM DataIOiMaxSenderV2 Sender                              
   WHERE Sender.mapJobID = @intJobID                              
    AND mapErrorCode IS NULL                              
   FOR XML PATH('eoi.Sender'), TYPE                              
  )                              
 FOR XML PATH('eoi.eoiMaxwebsite')                              
)   
                  
select @x                  
                    
END TRY                                           
BEGIN CATCH --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID) -- Store the Error Message in the var                                          
SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() AS varchar) + ';Error Message is: '                                         
+ ERROR_MESSAGE() + ';Error At Line:  ' + Cast(ERROR_LINE() AS varchar) --This will Raise the Error with the SP Name :: Error Message Set Above                                          
SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                        
RAISERROR(@varMessage, 16, 1)                                         
END CATCH; 



go
dba.stagetodbo
go
