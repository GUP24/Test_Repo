CREATE FUNCTION stage.CalcAge (@dteDateOfBirth datetime, @dteReferenceDate datetime)        
      
RETURNS int AS        
      
BEGIN       
 DECLARE @intAge  int       
 DECLARE @intYear int      
 DECLARE @intMonth int      
 DECLARE @intDay int      
 DECLARE @intValidDate int      
       
 SET @intAge = DATEDIFF(yyyy, @dteDateOfBirth, @dteReferenceDate)      
       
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
        
 IF @intValidDate = 0 OR (ISDATE(STR(YEAR(GETDATE())) + '/' + STR(@intMonth) + '/' + STR(@intDay)) = 0 AND @intDay = 29 AND @intMonth = 2)      
  SET @intDay = @intDay - 1            
       
 IF @dteReferenceDate < CONVERT(datetime, STR(YEAR(GETDATE())) + '/' + STR(@intMonth) + '/' + STR(@intDay), 101)    
  SET @intAge = @intAge - 1      
      
 RETURN @intAge      
END 

go
dba.stagetodbo
go
