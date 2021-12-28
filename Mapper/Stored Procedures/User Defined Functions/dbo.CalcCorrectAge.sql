if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[CalcAge]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[CalcCorrectAge]
GO



CREATE FUNCTION [dbo].[CalcCorrectAge] (@dteDateOfBirth datetime, @dteReferenceDate datetime)    
  
RETURNS int AS    
  
BEGIN   
 DECLARE @intAge  int   
 DECLARE @intYear int  
 DECLARE @intMonth int  
 DECLARE @intDay int  
 DECLARE @intValidDate int  
   
 SET @intAge = DATEDIFF(yyyy, @dteDateOfBirth, @dteReferenceDate)   -
						CASE WHEN	datepart(mm, @dteDateOfBirth) > datepart(mm, @dteReferenceDate)
									THEN 1
						     WHEN 	datepart(mm, @dteDateOfBirth) = datepart(mm, @dteReferenceDate)
									AND datepart(dd, @dteDateOfBirth) >	datepart(dd, @dteReferenceDate)
								THEN 1 
						ELSE 0 
						END -- BSG: 01/27/2010
							-- added logic due to a 'bug' in the datediff which rounds it up to a higher number 
   
 SET @intYear  = DATEPART(yyyy, @dteDateOfBirth)  
 SET @intMonth  = DATEPART(mm, @dteDateOfBirth)  
 SET @intDay  = DATEPART(dd, @dteDateOfBirth)  
   
 SET @intValidDate = 1  
   
 IF @intMonth = 2 AND @intDay = 29  
  BEGIN  
   IF RIGHT(CAST(@intYear AS varchar), 1) = '0'   
    BEGIN  
     IF (@intYear % 400) = 0  
      SET @intValidDate = 1  
    END  
   ELSE  
    BEGIN  
     IF (@intYear % 4) = 0  
      SET @intValidDate = 1  
     ELSE  
      SET @intValidDate = 0  
    END  
  END  
    
 IF @intValidDate = 0  
  SET @intDay = @intDay - 1  
   
 IF @dteReferenceDate < CONVERT(datetime, STR(@intYear) + '/' + STR(@intMonth) + '/' + STR(@intDay), 101)  
  SET @intAge = @intAge - 1  
  
 RETURN @intAge  
END
