  
--exec dba.UDFStageToDbo  
/****** Object:  User Defined Function dbo.mapMax3Date    Script Date: 2003-06-12 5:00:52 PM ******/  
CREATE FUNCTION [stage].[mapMin3Date] (@dtDate1 datetime, @dtDate2 datetime, @dtDate3 datetime)    
  
RETURNS datetime  
  
BEGIN   
 DECLARE @dtMinDate datetime  
  
 SET @dtMinDate = [dbo].[mapMinDate](@dtDate3, [dbo].[mapMinDate](@dtDate1, @dtDate2))  
   
 RETURN @dtMinDate  
END  
  
  
  
  
go
dba.stagetodbo
go
